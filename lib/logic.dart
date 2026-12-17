// Regras de negocio puras (sem tela). Tudo em reais e quilometros.

class Config {
  // ---------- Semaforo ----------
  bool useKm = true;
  double minKm = 1.5; // abaixo = vermelho
  double idealKm = 2.2; // acima = verde
  bool useHora = false;
  double minHora = 25;
  double idealHora = 40;
  bool useNota = false;
  double minNota = 4.7;

  // ---------- Cartao flutuante ----------
  String pos = 'top'; // top | bottom
  double fontSp = 16;
  double opacity = 0.92;
  int durSec = 8;
  bool dark = true;
  bool daltonico = false;
  bool showLucro = true;
  bool showNota = true;

  // ---------- Voz, som, print ----------
  bool voz = true;
  List<String> vozOrdem = ['valor', 'kmValor', 'lucro', 'horaValor'];
  bool sons = true;
  bool print = true;

  // ---------- Apps monitorados (Android) ----------
  bool appUber = true;
  bool app99 = true;
  bool appInDrive = false;

  // ---------- Veiculo e custos ----------
  bool veiculoFinanciado = true;
  double precoCombustivel = 5.80; // R$/litro
  double consumoKmL = 11; // km por litro
  double manutencaoKm = 0.12; // R$/km (oleo, pneus, pecas)
  double parcelaMes = 0; // financiamento ou aluguel
  double seguroMes = 0;
  double ipvaMes = 0; // IPVA + licenciamento dividido por 12
  double outrosFixosMes = 0; // lavagem, internet, MEI...
  int kmPorDia = 150; // estimativa de km rodados por dia trabalhado
  bool incluirFixoNaCorrida = true;

  // ---------- Metas ----------
  double metaMes = 6000;
  bool metaLiquida = true; // true = lucro liquido, false = ganho bruto
  // dias de trabalho: indice 0 = segunda ... 6 = domingo
  List<bool> diasTrabalho = [true, true, true, true, true, true, false];
  // peso de cada dia (sexta/sabado costumam render mais)
  List<double> pesoDia = [1, 1, 1, 1, 1.2, 1.3, 1];

  List<String> mensagens = [
    'Ola! Estou chegando ao local de embarque.',
    'Cheguei! Estou em frente ao local.',
    'Estou aguardando, ok?',
  ];

  // ----- derivados -----
  double get custoCombustivelKm =>
      consumoKmL <= 0 ? 0 : precoCombustivel / consumoKmL;
  double get custoVariavelKm => custoCombustivelKm + manutencaoKm;
  double get fixoMes => parcelaMes + seguroMes + ipvaMes + outrosFixosMes;
  int get diasTrabalhoPorSemana => diasTrabalho.where((d) => d).length;
  double get diasTrabalhoNoMes => diasTrabalhoPorSemana * 52 / 12;
  double get kmMes => kmPorDia * diasTrabalhoNoMes;
  double get fixoPorKm => kmMes <= 0 ? 0 : fixoMes / kmMes;
  double get fixoPorDia =>
      diasTrabalhoNoMes <= 0 ? 0 : fixoMes / diasTrabalhoNoMes;
  double get custoTotalKm => custoVariavelKm + fixoPorKm;
  // custo por km usado no cartao de cada corrida
  double get custoKmCorrida =>
      custoVariavelKm + (incluirFixoNaCorrida ? fixoPorKm : 0);

  Map<String, dynamic> toJson() => {
        'useKm': useKm,
        'minKm': minKm,
        'idealKm': idealKm,
        'useHora': useHora,
        'minHora': minHora,
        'idealHora': idealHora,
        'useNota': useNota,
        'minNota': minNota,
        'pos': pos,
        'fontSp': fontSp,
        'opacity': opacity,
        'durSec': durSec,
        'dark': dark,
        'daltonico': daltonico,
        'showLucro': showLucro,
        'showNota': showNota,
        'voz': voz,
        'vozOrdem': vozOrdem,
        'sons': sons,
        'print': print,
        'appUber': appUber,
        'app99': app99,
        'appInDrive': appInDrive,
        'veiculoFinanciado': veiculoFinanciado,
        'precoCombustivel': precoCombustivel,
        'consumoKmL': consumoKmL,
        'manutencaoKm': manutencaoKm,
        'parcelaMes': parcelaMes,
        'seguroMes': seguroMes,
        'ipvaMes': ipvaMes,
        'outrosFixosMes': outrosFixosMes,
        'kmPorDia': kmPorDia,
        'incluirFixoNaCorrida': incluirFixoNaCorrida,
        'metaMes': metaMes,
        'metaLiquida': metaLiquida,
        'diasTrabalho': diasTrabalho,
        'pesoDia': pesoDia,
        'mensagens': mensagens,
        // enviado ao modulo Android:
        'custoKm': custoKmCorrida,
      };

  static double _d(dynamic v, double def) =>
      v is num ? v.toDouble() : def;
  static bool _b(dynamic v, bool def) => v is bool ? v : def;

  static Config fromJson(Map<String, dynamic> j) {
    final c = Config();
    c.useKm = _b(j['useKm'], c.useKm);
    c.minKm = _d(j['minKm'], c.minKm);
    c.idealKm = _d(j['idealKm'], c.idealKm);
    c.useHora = _b(j['useHora'], c.useHora);
    c.minHora = _d(j['minHora'], c.minHora);
    c.idealHora = _d(j['idealHora'], c.idealHora);
    c.useNota = _b(j['useNota'], c.useNota);
    c.minNota = _d(j['minNota'], c.minNota);
    c.pos = j['pos'] == 'bottom' ? 'bottom' : 'top';
    c.fontSp = _d(j['fontSp'], c.fontSp);
    c.opacity = _d(j['opacity'], c.opacity);
    c.durSec = j['durSec'] is num ? (j['durSec'] as num).toInt() : c.durSec;
    c.dark = _b(j['dark'], c.dark);
    c.daltonico = _b(j['daltonico'], c.daltonico);
    c.showLucro = _b(j['showLucro'], c.showLucro);
    c.showNota = _b(j['showNota'], c.showNota);
    c.voz = _b(j['voz'], c.voz);
    if (j['vozOrdem'] is List) {
      c.vozOrdem = (j['vozOrdem'] as List).map((e) => e.toString()).toList();
    }
    c.sons = _b(j['sons'], c.sons);
    c.print = _b(j['print'], c.print);
    c.appUber = _b(j['appUber'], c.appUber);
    c.app99 = _b(j['app99'], c.app99);
    c.appInDrive = _b(j['appInDrive'], c.appInDrive);
    c.veiculoFinanciado = _b(j['veiculoFinanciado'], c.veiculoFinanciado);
    c.precoCombustivel = _d(j['precoCombustivel'], c.precoCombustivel);
    c.consumoKmL = _d(j['consumoKmL'], c.consumoKmL);
    c.manutencaoKm = _d(j['manutencaoKm'], c.manutencaoKm);
    c.parcelaMes = _d(j['parcelaMes'], c.parcelaMes);
    c.seguroMes = _d(j['seguroMes'], c.seguroMes);
    c.ipvaMes = _d(j['ipvaMes'], c.ipvaMes);
    c.outrosFixosMes = _d(j['outrosFixosMes'], c.outrosFixosMes);
    c.kmPorDia =
        j['kmPorDia'] is num ? (j['kmPorDia'] as num).toInt() : c.kmPorDia;
    c.incluirFixoNaCorrida =
        _b(j['incluirFixoNaCorrida'], c.incluirFixoNaCorrida);
    c.metaMes = _d(j['metaMes'], c.metaMes);
    c.metaLiquida = _b(j['metaLiquida'], c.metaLiquida);
    if (j['diasTrabalho'] is List && (j['diasTrabalho'] as List).length == 7) {
      c.diasTrabalho =
          (j['diasTrabalho'] as List).map((e) => e == true).toList();
    }
    if (j['pesoDia'] is List && (j['pesoDia'] as List).length == 7) {
      c.pesoDia = (j['pesoDia'] as List)
          .map((e) => e is num ? e.toDouble() : 1.0)
          .toList();
    }
    if (j['mensagens'] is List) {
      c.mensagens = (j['mensagens'] as List).map((e) => e.toString()).toList();
    }
    return c;
  }
}

// ---------------------------------------------------------------
// Avaliacao de uma corrida (usada pela calculadora manual e igual
// a logica que o modulo Android aplica no cartao flutuante)
// ---------------------------------------------------------------
enum Semaforo { verde, amarelo, vermelho }

class Avaliacao {
  final double valor;
  final double km;
  final double minutos;
  final double? nota;
  final double rKm;
  final double rHora;
  final double lucro;
  final double lucroPct;
  final Semaforo cor;
  Avaliacao(this.valor, this.km, this.minutos, this.nota, this.rKm, this.rHora,
      this.lucro, this.lucroPct, this.cor);
}

Avaliacao avaliarCorrida(Config c,
    {required double valor,
    required double km,
    required double minutos,
    double? nota}) {
  final rKm = km > 0 ? valor / km : 0.0;
  final rHora = minutos > 0 ? valor / (minutos / 60) : 0.0;
  final lucro = valor - km * c.custoKmCorrida;
  final pct = valor > 0 ? lucro / valor * 100 : 0.0;

  var algumVermelho = false;
  var todosVerdes = true;
  var criterios = 0;

  void checa(bool usa, double v, double minimo, double ideal) {
    if (!usa) return;
    criterios++;
    if (v < minimo) algumVermelho = true;
    if (v < ideal) todosVerdes = false;
  }

  checa(c.useKm, rKm, c.minKm, c.idealKm);
  checa(c.useHora, rHora, c.minHora, c.idealHora);
  if (c.useNota && nota != null) {
    criterios++;
    if (nota < c.minNota) algumVermelho = true;
    if (nota < c.minNota) todosVerdes = false;
  }

  Semaforo cor;
  if (criterios == 0) {
    cor = Semaforo.amarelo;
  } else if (algumVermelho) {
    cor = Semaforo.vermelho;
  } else if (todosVerdes) {
    cor = Semaforo.verde;
  } else {
    cor = Semaforo.amarelo;
  }
  return Avaliacao(valor, km, minutos, nota, rKm, rHora, lucro, pct, cor);
}

// ---------------------------------------------------------------
// Metas
// ---------------------------------------------------------------
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseKey(String k) {
  final p = k.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// Lista os dias de trabalho do mes de [ref].
List<DateTime> diasDeTrabalhoDoMes(Config c, DateTime ref) {
  final ultimo = DateTime(ref.year, ref.month + 1, 0).day;
  final out = <DateTime>[];
  for (var d = 1; d <= ultimo; d++) {
    final dt = DateTime(ref.year, ref.month, d);
    if (c.diasTrabalho[dt.weekday - 1]) out.add(dt);
  }
  return out;
}

/// Meta base de cada dia de trabalho (sem ajustes), proporcional ao peso.
Map<String, double> metasBase(Config c, DateTime ref) {
  final dias = diasDeTrabalhoDoMes(c, ref);
  final somaPeso =
      dias.fold<double>(0, (s, d) => s + c.pesoDia[d.weekday - 1]);
  final out = <String, double>{};
  if (somaPeso <= 0) return out;
  for (final d in dias) {
    out[dateKey(d)] = c.metaMes * c.pesoDia[d.weekday - 1] / somaPeso;
  }
  return out;
}

enum ModoAjuste { igual, proporcional }

/// Calcula os novos overrides depois de fechar um dia.
/// [diferenca] = resultado real - meta do dia (positivo = passou da meta).
/// [metasAtuais] = metas vigentes de TODOS os dias restantes.
/// Retorna o novo valor de meta para cada dia restante.
Map<String, double> redistribuir(
    Map<String, double> metasRestantes, double diferenca, ModoAjuste modo) {
  final out = <String, double>{};
  if (metasRestantes.isEmpty) return out;
  final soma = metasRestantes.values.fold<double>(0, (s, v) => s + v);
  final n = metasRestantes.length;
  metasRestantes.forEach((k, v) {
    double delta;
    if (modo == ModoAjuste.igual || soma <= 0) {
      delta = diferenca / n;
    } else {
      delta = diferenca * (v / soma);
    }
    final novo = v - delta; // passou da meta => diminui; ficou abaixo => aumenta
    out[k] = novo < 0 ? 0 : novo;
  });
  return out;
}
