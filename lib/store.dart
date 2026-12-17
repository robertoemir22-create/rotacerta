import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'logic.dart';
import 'native.dart';

class Entry {
  final String id;
  final String date; // yyyy-MM-dd
  final String tipo; // 'ganho' | 'despesa'
  final double valor;
  final String desc; // plataforma (ganho) ou categoria (despesa)
  Entry(this.id, this.date, this.tipo, this.valor, this.desc);

  Map<String, dynamic> toJson() =>
      {'id': id, 'date': date, 'tipo': tipo, 'valor': valor, 'desc': desc};

  static Entry fromJson(Map<String, dynamic> j) => Entry(
        j['id']?.toString() ?? '',
        j['date']?.toString() ?? '',
        j['tipo']?.toString() ?? 'ganho',
        (j['valor'] as num?)?.toDouble() ?? 0,
        j['desc']?.toString() ?? '',
      );
}

class AppState extends ChangeNotifier {
  Config cfg = Config();
  List<Entry> entries = [];
  Map<String, double> kmDia = {};
  Set<String> fechados = {};
  Map<String, double> overrides = {};
  // ajustes aplicados ao fechar cada dia (valor anterior da meta; -1 = sem ajuste)
  Map<String, Map<String, double>> ajustePorDia = {};
  bool carregado = false;

  static const _k = 'rotacerta_state_v1';

  Future<void> carregar() async {
    final sp = await SharedPreferences.getInstance();
    final s = sp.getString(_k);
    if (s != null) {
      try {
        final j = jsonDecode(s) as Map<String, dynamic>;
        cfg = Config.fromJson(
            Map<String, dynamic>.from(j['cfg'] as Map? ?? <String, dynamic>{}));
        entries = ((j['entries'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Entry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        kmDia = ((j['kmDia'] as Map?) ?? {})
            .map((k, v) => MapEntry(k.toString(), (v as num).toDouble()));
        fechados = ((j['fechados'] as List?) ?? []).map((e) => '$e').toSet();
        overrides = ((j['overrides'] as Map?) ?? {})
            .map((k, v) => MapEntry(k.toString(), (v as num).toDouble()));
        ajustePorDia = ((j['ajustePorDia'] as Map?) ?? {}).map((k, v) =>
            MapEntry(
                k.toString(),
                (v as Map).map((a, b) =>
                    MapEntry(a.toString(), (b as num).toDouble()))));
      } catch (_) {
        // dados corrompidos: comeca limpo
      }
    }
    carregado = true;
    Native.salvarConfig(cfg.toJson());
    notifyListeners();
  }

  Future<void> _salvar() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
        _k,
        jsonEncode({
          'cfg': cfg.toJson(),
          'entries': entries.map((e) => e.toJson()).toList(),
          'kmDia': kmDia,
          'fechados': fechados.toList(),
          'overrides': overrides,
          'ajustePorDia': ajustePorDia,
        }));
    Native.salvarConfig(cfg.toJson());
  }

  void mudou() {
    _salvar();
    notifyListeners();
  }

  // ---------------- lancamentos ----------------
  void addEntry(String date, String tipo, double valor, String desc) {
    entries.add(Entry(
        DateTime.now().microsecondsSinceEpoch.toString(), date, tipo, valor, desc));
    mudou();
  }

  void removeEntry(String id) {
    entries.removeWhere((e) => e.id == id);
    mudou();
  }

  void setKm(String date, double km) {
    kmDia[date] = km;
    mudou();
  }

  // ---------------- numeros do dia ----------------
  List<Entry> doDia(String key) => entries.where((e) => e.date == key).toList();

  double ganhos(String key) => entries
      .where((e) => e.date == key && e.tipo == 'ganho')
      .fold(0.0, (s, e) => s + e.valor);

  double despesasLancadas(String key) => entries
      .where((e) => e.date == key && e.tipo == 'despesa')
      .fold(0.0, (s, e) => s + e.valor);

  double km(String key) => kmDia[key] ?? 0;

  double custoVariavel(String key) => km(key) * cfg.custoVariavelKm;

  bool _diaAtivo(String key) {
    final dt = parseKey(key);
    return cfg.diasTrabalho[dt.weekday - 1] ||
        ganhos(key) > 0 ||
        km(key) > 0;
  }

  double fixoDoDia(String key) => _diaAtivo(key) ? cfg.fixoPorDia : 0;

  /// Total de despesas do dia (lancadas + combustivel/manutencao por km + fixo)
  double despesasTotais(String key) =>
      despesasLancadas(key) + custoVariavel(key) + fixoDoDia(key);

  double lucro(String key) => ganhos(key) - despesasTotais(key);

  /// Valor que conta para a meta (liquido ou bruto, conforme configuracao)
  double resultado(String key) =>
      cfg.metaLiquida ? lucro(key) : ganhos(key);

  // ---------------- metas ----------------
  Map<String, double> metasDoMes(DateTime ref) {
    final base = metasBase(cfg, ref);
    final out = <String, double>{};
    base.forEach((k, v) => out[k] = overrides[k] ?? v);
    return out;
  }

  double metaDoDia(String key) {
    final ref = parseKey(key);
    return metasDoMes(ref)[key] ?? 0;
  }

  List<String> _chavesDoMes(DateTime ref) {
    final prefixo =
        '${ref.year.toString().padLeft(4, '0')}-${ref.month.toString().padLeft(2, '0')}-';
    final s = <String>{};
    for (final e in entries) {
      if (e.date.startsWith(prefixo)) s.add(e.date);
    }
    for (final k in kmDia.keys) {
      if (k.startsWith(prefixo) && (kmDia[k] ?? 0) > 0) s.add(k);
    }
    s.addAll(diasDeTrabalhoDoMes(cfg, ref)
        .map(dateKey)
        .where((k) => fechados.contains(k)));
    return s.toList();
  }

  double acumuladoMes(DateTime ref) {
    var total = 0.0;
    for (final k in _chavesDoMes(ref)) {
      total += resultado(k);
    }
    return total;
  }

  double ganhosMes(DateTime ref) =>
      _chavesDoMes(ref).fold(0.0, (s, k) => s + ganhos(k));

  double despesasMes(DateTime ref) =>
      _chavesDoMes(ref).fold(0.0, (s, k) => s + despesasTotais(k));

  double kmMes(DateTime ref) =>
      _chavesDoMes(ref).fold(0.0, (s, k) => s + km(k));

  /// Dias de trabalho de hoje em diante que ainda nao foram fechados.
  List<String> diasRestantes(DateTime hoje) {
    final h = DateTime(hoje.year, hoje.month, hoje.day);
    return diasDeTrabalhoDoMes(cfg, h)
        .where((d) => !d.isBefore(h) && !fechados.contains(dateKey(d)))
        .map(dateKey)
        .toList();
  }

  /// Quanto falta por dia para bater a meta do mes, sem ajustes.
  double necessarioPorDia(DateTime hoje) {
    final restantes = diasRestantes(hoje);
    if (restantes.isEmpty) return 0;
    final falta = cfg.metaMes - acumuladoMes(hoje);
    return (falta < 0 ? 0 : falta) / restantes.length;
  }

  /// Dias de trabalho ja passados que o usuario ainda nao fechou.
  List<String> pendentes(DateTime hoje) {
    final h = DateTime(hoje.year, hoje.month, hoje.day);
    return diasDeTrabalhoDoMes(cfg, h)
        .where((d) => d.isBefore(h) && !fechados.contains(dateKey(d)))
        .map(dateKey)
        .toList();
  }

  /// Dias restantes que seriam afetados ao fechar [key].
  Map<String, double> _alvosDoAjuste(String key, DateTime hoje) {
    final h = DateTime(hoje.year, hoje.month, hoje.day);
    final dia = parseKey(key);
    final inicio = dia.add(const Duration(days: 1));
    final ini = inicio.isAfter(h) ? inicio : h;
    final metas = metasDoMes(dia);
    final out = <String, double>{};
    for (final d in diasDeTrabalhoDoMes(cfg, dia)) {
      final k = dateKey(d);
      if (d.isBefore(ini) || k == key || fechados.contains(k)) continue;
      out[k] = metas[k] ?? 0;
    }
    return out;
  }

  double diferenca(String key) => resultado(key) - metaDoDia(key);

  /// Pre-visualizacao: novas metas dos dias restantes, sem gravar.
  Map<String, double> simular(String key, ModoAjuste modo, DateTime hoje) {
    final alvos = _alvosDoAjuste(key, hoje);
    return redistribuir(alvos, diferenca(key), modo);
  }

  /// Fecha o dia. Se [modo] for nulo, apenas fecha sem ajustar as metas.
  void fecharDia(String key, ModoAjuste? modo, DateTime hoje) {
    if (modo != null) {
      final novo = simular(key, modo, hoje);
      ajustePorDia[key] = {for (final k in novo.keys) k: overrides[k] ?? -1.0};
      overrides.addAll(novo);
    }
    fechados.add(key);
    mudou();
  }

  void reabrirDia(String key) {
    final prev = ajustePorDia.remove(key);
    if (prev != null) {
      prev.forEach((k, v) {
        if (v < 0) {
          overrides.remove(k);
        } else {
          overrides[k] = v;
        }
      });
    }
    fechados.remove(key);
    mudou();
  }

  void zerarAjustes() {
    overrides.clear();
    ajustePorDia.clear();
    mudou();
  }
}
