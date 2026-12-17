import 'package:flutter/material.dart';

import 'logic.dart';
import 'native.dart';
import 'store.dart';
import 'ui.dart';

class PageOfertas extends StatefulWidget {
  final AppState s;
  const PageOfertas(this.s, {super.key});

  @override
  State<PageOfertas> createState() => _PageOfertasState();
}

class _PageOfertasState extends State<PageOfertas> with WidgetsBindingObserver {
  List<Map<String, dynamic>> _ofertas = [];
  bool _ativo = false;

  final _valor = TextEditingController();
  final _km = TextEditingController();
  final _min = TextEditingController();
  final _nota = TextEditingController();
  Avaliacao? _res;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _atualizar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _valor.dispose();
    _km.dispose();
    _min.dispose();
    _nota.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _atualizar();
  }

  Future<void> _atualizar() async {
    final a = await Native.servicoAtivo();
    final o = await Native.ofertas();
    if (!mounted) return;
    setState(() {
      _ativo = a;
      _ofertas = o;
    });
  }

  void _calcular() {
    final v = lerNumero(_valor.text) ?? 0;
    final k = lerNumero(_km.text) ?? 0;
    final m = lerNumero(_min.text) ?? 0;
    final n = lerNumero(_nota.text);
    if (v <= 0 || k <= 0) {
      aviso(context, 'Informe ao menos o valor e os km da corrida.');
      return;
    }
    setState(() {
      _res = avaliarCorrida(widget.s.cfg,
          valor: v, km: k, minutos: m, nota: (n == null || n <= 0) ? null : n);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.s.cfg;
    return RefreshIndicator(
      onRefresh: _atualizar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SizedBox(height: 4),
          const Text('Corridas',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          if (Native.disponivel) _statusAndroid(context),
          if (!Native.disponivel)
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline, color: kAzul),
                title: Text('No iPhone, use a calculadora'),
                subtitle: Text(
                    'O iOS não deixa um app ler a tela da Uber/99 nem mostrar cartão por cima deles. Digite os dados da corrida abaixo e veja o semáforo.'),
              ),
            ),
          const SizedBox(height: 12),
          Bloco(
            titulo: 'CALCULADORA DE CORRIDA',
            filhos: [
              Row(children: [
                Expanded(child: _campo(_valor, 'Valor', 'R\$ ')),
                const SizedBox(width: 10),
                Expanded(child: _campo(_km, 'Distância', null, 'km')),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _campo(_min, 'Tempo', null, 'min')),
                const SizedBox(width: 10),
                Expanded(child: _campo(_nota, 'Nota (opcional)', null)),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _calcular, child: const Text('Analisar corrida')),
              ),
              if (_res != null) ...[
                const SizedBox(height: 14),
                _ResultadoCorrida(_res!, c.daltonico),
              ],
            ],
          ),
          if (Native.disponivel) ...[
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(
                  child: Text('Histórico',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              if (_ofertas.isNotEmpty)
                TextButton(
                    onPressed: () async {
                      await Native.limparOfertas();
                      _atualizar();
                    },
                    child: const Text('Limpar')),
            ]),
            if (_ofertas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text(
                    'As ofertas lidas da Uber e da 99 aparecem aqui, com o semáforo de cada uma.',
                    style: TextStyle(color: Colors.white54)),
              ),
            for (final o in _ofertas) _CartaoOferta(o, c),
          ],
        ],
      ),
    );
  }

  Widget _campo(TextEditingController ctl, String rot, String? prefixo,
      [String? sufixo]) {
    return TextField(
      controller: ctl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
          labelText: rot,
          prefixText: prefixo,
          suffixText: sufixo,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
    );
  }

  Widget _statusAndroid(BuildContext context) {
    return Card(
      color: (_ativo ? kVerde : kAmarelo).withValues(alpha: 0.15),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(_ativo ? Icons.check_circle : Icons.warning_amber,
                  color: _ativo ? kVerde : kAmarelo),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    _ativo
                        ? 'Leitura de ofertas ligada'
                        : 'Leitura de ofertas desligada',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 6),
            Text(
                _ativo
                    ? 'Abra a Uber ou a 99 como motorista. Quando uma corrida tocar, o cartão colorido aparece sozinho.'
                    : 'Ative o "RotaCerta" em Acessibilidade para o app enxergar as ofertas. Ele só lê a tela da Uber/99 e não envia nada para a internet.',
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              if (!_ativo)
                FilledButton(
                    onPressed: () => Native.abrirAcessibilidade(),
                    child: const Text('Ativar agora')),
              OutlinedButton(
                  onPressed: () async {
                    final ok = await Native.testarCartao();
                    if (!ok && context.mounted) {
                      aviso(context,
                          'Ative o RotaCerta em Acessibilidade primeiro.');
                    }
                  },
                  child: const Text('Testar cartão')),
            ]),
          ],
        ),
      ),
    );
  }
}

class _ResultadoCorrida extends StatelessWidget {
  final Avaliacao a;
  final bool dalt;
  const _ResultadoCorrida(this.a, this.dalt);

  @override
  Widget build(BuildContext context) {
    final cor = corSemaforo(a.cor, dalt);
    final txt = a.cor == Semaforo.verde
        ? 'Vale a pena'
        : a.cor == Semaforo.amarelo
            ? 'Mais ou menos'
            : 'Não compensa';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: cor.withValues(alpha: 0.18),
          border: Border.all(color: cor, width: 2),
          borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(txt,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w900, color: cor)),
          const SizedBox(height: 8),
          LinhaValor('Valor por km', 'R\$ ${num2(a.rKm)}'),
          if (a.minutos > 0) LinhaValor('Valor por hora', 'R\$ ${num2(a.rHora)}'),
          LinhaValor('Lucro estimado', brl(a.lucro), forte: true),
          LinhaValor('Margem de lucro', '${num2(a.lucroPct, 0)}%'),
        ],
      ),
    );
  }
}

class _CartaoOferta extends StatelessWidget {
  final Map<String, dynamic> o;
  final Config c;
  const _CartaoOferta(this.o, this.c);

  @override
  Widget build(BuildContext context) {
    double d(String k) => (o[k] as num?)?.toDouble() ?? 0;
    final cor = (o['cor'] ?? 'amarelo').toString();
    final semaforo = cor == 'verde'
        ? Semaforo.verde
        : cor == 'vermelho'
            ? Semaforo.vermelho
            : Semaforo.amarelo;
    final corW = corSemaforo(semaforo, c.daltonico);
    final ts = (o['ts'] as num?)?.toInt() ?? 0;
    final dt = DateTime.fromMillisecondsSinceEpoch(ts);
    final hora =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    final end = (o['destino'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
              border: Border(left: BorderSide(color: corW, width: 6))),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text('${o['app'] ?? ''}  •  $hora',
                    style: const TextStyle(color: Colors.white54)),
                const Spacer(),
                Text(brl(d('valor')),
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 6),
              Text(
                  'R\$ ${num2(d('rKm'))}/km  •  R\$ ${num2(d('rHora'), 0)}/h  •  lucro ${brl(d('lucro'))}',
                  style: const TextStyle(color: Colors.white70)),
              Text('${num2(d('km'), 1)} km  •  ${num2(d('min'), 0)} min',
                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
              if (end.isNotEmpty)
                TextButton.icon(
                  onPressed: () => Native.abrirMapa(end),
                  icon: const Icon(Icons.map, size: 18),
                  label: const Text('Abrir no mapa'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
