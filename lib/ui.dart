import 'package:flutter/material.dart';

import 'logic.dart';

const kVerde = Color(0xFF22C55E);
const kAmarelo = Color(0xFFF5B301);
const kVermelho = Color(0xFFEF4444);
const kAzul = Color(0xFF3B82F6);
const kFundo = Color(0xFF0E1116);
const kCard = Color(0xFF181D25);

String _milhar(String inteiro) {
  final b = StringBuffer();
  for (var i = 0; i < inteiro.length; i++) {
    if (i > 0 && (inteiro.length - i) % 3 == 0) b.write('.');
    b.write(inteiro[i]);
  }
  return b.toString();
}

String brl(double v) {
  final neg = v < 0;
  final s = v.abs().toStringAsFixed(2).split('.');
  return '${neg ? '-' : ''}R\$ ${_milhar(s[0])},${s[1]}';
}

String num2(double v, [int casas = 2]) =>
    v.toStringAsFixed(casas).replaceAll('.', ',');

const _meses = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho',
  'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
];
const _dias = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
const diasLongos = [
  'Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'
];

String nomeMes(DateTime d) => '${_meses[d.month - 1]} de ${d.year}';
String dataCurta(DateTime d) =>
    '${_dias[d.weekday - 1]}, ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

Color corSemaforo(Semaforo s, bool daltonico) {
  if (daltonico) {
    switch (s) {
      case Semaforo.verde:
        return const Color(0xFF1E88E5);
      case Semaforo.amarelo:
        return const Color(0xFFFFC107);
      case Semaforo.vermelho:
        return const Color(0xFFD81B60);
    }
  }
  switch (s) {
    case Semaforo.verde:
      return kVerde;
    case Semaforo.amarelo:
      return kAmarelo;
    case Semaforo.vermelho:
      return kVermelho;
  }
}

ThemeData temaApp() {
  final base = ColorScheme.fromSeed(
      seedColor: kVerde, brightness: Brightness.dark, surface: kFundo);
  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: kFundo,
    appBarTheme: const AppBarTheme(
        backgroundColor: kFundo, elevation: 0, centerTitle: false),
    navigationBarTheme: NavigationBarThemeData(
        backgroundColor: kCard,
        indicatorColor: kVerde.withValues(alpha: 0.25)),
    cardTheme: CardThemeData(
        color: kCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
  );
}

// ---------------------------------------------------------------
// Pecas reutilizaveis
// ---------------------------------------------------------------
class Bloco extends StatelessWidget {
  final String? titulo;
  final List<Widget> filhos;
  final EdgeInsets padding;
  const Bloco(
      {super.key,
      this.titulo,
      required this.filhos,
      this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (titulo != null) ...[
              Text(titulo!,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: Colors.white60)),
              const SizedBox(height: 10),
            ],
            ...filhos,
          ],
        ),
      ),
    );
  }
}

class Metrica extends StatelessWidget {
  final String rotulo;
  final String valor;
  final Color? cor;
  const Metrica(this.rotulo, this.valor, {super.key, this.cor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo,
              style: const TextStyle(fontSize: 12, color: Colors.white54)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(valor,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: cor)),
          ),
        ],
      ),
    );
  }
}

class LinhaValor extends StatelessWidget {
  final String rotulo;
  final String valor;
  final bool forte;
  final Color? cor;
  const LinhaValor(this.rotulo, this.valor,
      {super.key, this.forte = false, this.cor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
              child: Text(rotulo,
                  style: TextStyle(
                      color: forte ? Colors.white : Colors.white70,
                      fontWeight: forte ? FontWeight.w700 : FontWeight.w400))),
          Text(valor,
              style: TextStyle(
                  fontWeight: forte ? FontWeight.w800 : FontWeight.w600,
                  color: cor)),
        ],
      ),
    );
  }
}

class Barra extends StatelessWidget {
  final double pct; // 0..1+
  final Color cor;
  const Barra(this.pct, {super.key, this.cor = kVerde});

  @override
  Widget build(BuildContext context) {
    final p = pct.isNaN ? 0.0 : pct.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: p,
        minHeight: 12,
        backgroundColor: Colors.white12,
        valueColor: AlwaysStoppedAnimation(cor),
      ),
    );
  }
}

Future<double?> pedirNumero(BuildContext context, String titulo, double atual,
    {String? sufixo, bool permiteZero = true}) {
  final ctl = TextEditingController(
      text: atual == 0 ? '' : atual.toString().replaceAll('.', ','));
  return showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: TextField(
        controller: ctl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(suffixText: sufixo),
        onSubmitted: (_) => Navigator.pop(ctx, _lerNumero(ctl.text)),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, _lerNumero(ctl.text)),
            child: const Text('Salvar')),
      ],
    ),
  );
}

double? _lerNumero(String t) {
  final s = t.trim().replaceAll('R\$', '').replaceAll(' ', '');
  if (s.isEmpty) return 0;
  final limpo = s.contains(',') ? s.replaceAll('.', '').replaceAll(',', '.') : s;
  return double.tryParse(limpo);
}

double? lerNumero(String t) => _lerNumero(t);

/// Linha de configuracao que abre um dialogo para editar um numero.
class TileNumero extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final double valor;
  final String Function(double) formato;
  final String? sufixo;
  final void Function(double) onChanged;
  const TileNumero(
      {super.key,
      required this.titulo,
      this.subtitulo,
      required this.valor,
      required this.formato,
      this.sufixo,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(titulo),
      subtitle: subtitulo == null ? null : Text(subtitulo!),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: Colors.white10, borderRadius: BorderRadius.circular(10)),
        child: Text(formato(valor),
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      onTap: () async {
        final r = await pedirNumero(context, titulo, valor, sufixo: sufixo);
        if (r != null) onChanged(r);
      },
    );
  }
}

void aviso(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}
