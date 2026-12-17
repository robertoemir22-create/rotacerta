import 'package:flutter/material.dart';

import 'logic.dart';
import 'store.dart';
import 'ui.dart';

class PageHoje extends StatelessWidget {
  final AppState s;
  const PageHoje(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();
    final key = dateKey(hoje);
    final meta = s.metaDoDia(key);
    final res = s.resultado(key);
    final pct = meta > 0 ? res / meta : 0.0;
    final lucro = s.lucro(key);
    final fechado = s.fechados.contains(key);
    final pend = s.pendentes(hoje);
    final lancs = s.doDia(key).reversed.toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(dataCurta(hoje),
            style: const TextStyle(fontSize: 14, color: Colors.white54)),
        const SizedBox(height: 4),
        const Text('Hoje',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        if (pend.isNotEmpty) ...[
          _AvisoPendentes(s, pend),
          const SizedBox(height: 12),
        ],
        Bloco(
          titulo: s.cfg.metaLiquida ? 'META DO DIA (LUCRO)' : 'META DO DIA (BRUTO)',
          filhos: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(brl(res),
                        style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: res >= meta && meta > 0 ? kVerde : null)),
                  ),
                ),
                Text('de ${brl(meta)}',
                    style: const TextStyle(color: Colors.white60)),
              ],
            ),
            const SizedBox(height: 10),
            Barra(pct, cor: pct >= 1 ? kVerde : kAzul),
            const SizedBox(height: 8),
            Text(
              meta <= 0
                  ? 'Hoje não é dia de trabalho na sua agenda.'
                  : res >= meta
                      ? 'Meta batida! Sobraram ${brl(res - meta)}.'
                      : 'Faltam ${brl(meta - res)} para bater a meta.',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Bloco(
          titulo: 'RESUMO DO DIA',
          filhos: [
            Row(children: [
              Metrica('Ganhos', brl(s.ganhos(key))),
              Metrica('Despesas', brl(s.despesasTotais(key)), cor: kVermelho),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Metrica('Lucro', brl(lucro), cor: lucro >= 0 ? kVerde : kVermelho),
              Metrica('Km rodados', num2(s.km(key), 0)),
            ]),
            const Divider(height: 26),
            LinhaValor('Combustível e manutenção', brl(s.custoVariavel(key))),
            LinhaValor('Fixo do dia (parcela, seguro...)', brl(s.fixoDoDia(key))),
            LinhaValor('Despesas lançadas', brl(s.despesasLancadas(key))),
            if (s.km(key) > 0)
              LinhaValor('Lucro por km', 'R\$ ${num2(lucro / s.km(key))}'),
          ],
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: FilledButton.icon(
                  onPressed: () => _novoLancamento(context, 'ganho'),
                  icon: const Icon(Icons.add),
                  label: const Text('Ganho'))),
          const SizedBox(width: 10),
          Expanded(
              child: FilledButton.tonalIcon(
                  onPressed: () => _novoLancamento(context, 'despesa'),
                  icon: const Icon(Icons.remove),
                  label: const Text('Despesa'))),
          const SizedBox(width: 10),
          Expanded(
              child: OutlinedButton.icon(
                  onPressed: () async {
                    final r = await pedirNumero(
                        context, 'Km rodados hoje', s.km(key),
                        sufixo: 'km');
                    if (r != null) s.setKm(key, r);
                  },
                  icon: const Icon(Icons.speed),
                  label: const Text('Km'))),
        ]),
        const SizedBox(height: 12),
        if (!fechado)
          OutlinedButton.icon(
            onPressed: () => fecharDiaDialogo(context, s, key),
            icon: const Icon(Icons.flag),
            label: const Text('Fechar o dia e ajustar metas'),
          )
        else
          OutlinedButton.icon(
            onPressed: () => s.reabrirDia(key),
            icon: const Icon(Icons.lock_open),
            label: const Text('Dia fechado — reabrir'),
          ),
        const SizedBox(height: 16),
        const Text('Lançamentos',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        if (lancs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('Nada lançado hoje ainda.',
                style: TextStyle(color: Colors.white54)),
          ),
        for (final e in lancs)
          Dismissible(
            key: ValueKey(e.id),
            direction: DismissDirection.endToStart,
            background: Container(
                color: kVermelho,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Icon(Icons.delete)),
            onDismissed: (_) => s.removeEntry(e.id),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor:
                    (e.tipo == 'ganho' ? kVerde : kVermelho).withValues(alpha: 0.2),
                child: Icon(e.tipo == 'ganho' ? Icons.arrow_upward : Icons.arrow_downward,
                    color: e.tipo == 'ganho' ? kVerde : kVermelho),
              ),
              title: Text(e.desc.isEmpty ? e.tipo : e.desc),
              trailing: Text(
                  '${e.tipo == 'ganho' ? '+' : '-'} ${brl(e.valor)}',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: e.tipo == 'ganho' ? kVerde : kVermelho)),
            ),
          ),
        if (lancs.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Deslize para a esquerda para apagar.',
                style: TextStyle(fontSize: 12, color: Colors.white38)),
          ),
      ],
    );
  }

  Future<void> _novoLancamento(BuildContext context, String tipo) async {
    final ganho = tipo == 'ganho';
    final opcoes = ganho
        ? ['Uber', '99', 'inDrive', 'Particular', 'Gorjeta', 'Outro']
        : ['Combustível', 'Alimentação', 'Lavagem', 'Pedágio', 'Manutenção', 'Outro'];
    final valorCtl = TextEditingController();
    var escolha = opcoes.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(ganho ? 'Novo ganho' : 'Nova despesa'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: valorCtl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Valor', prefixText: 'R\$ '),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final o in opcoes)
                    ChoiceChip(
                        label: Text(o),
                        selected: escolha == o,
                        onSelected: (_) => setSt(() => escolha = o)),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Adicionar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final v = lerNumero(valorCtl.text);
    if (v == null || v <= 0) return;
    s.addEntry(dateKey(DateTime.now()), tipo, v, escolha);
  }
}

class _AvisoPendentes extends StatelessWidget {
  final AppState s;
  final List<String> pend;
  const _AvisoPendentes(this.s, this.pend);

  @override
  Widget build(BuildContext context) {
    return Card(
      color: kAmarelo.withValues(alpha: 0.15),
      child: ListTile(
        leading: const Icon(Icons.event_busy, color: kAmarelo),
        title: Text(pend.length == 1
            ? '1 dia anterior sem fechar'
            : '${pend.length} dias anteriores sem fechar'),
        subtitle: const Text('Feche para recalcular a meta dos dias restantes.'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => fecharDiaDialogo(context, s, pend.first),
      ),
    );
  }
}

/// Dialogo central do app: fecha o dia e deixa escolher como redistribuir
/// o que passou (ou faltou) da meta entre os dias restantes.
Future<void> fecharDiaDialogo(
    BuildContext context, AppState s, String key) async {
  final hoje = DateTime.now();
  final dif = s.diferenca(key);
  final restantes = s.simular(key, ModoAjuste.igual, hoje);
  final data = parseKey(key);

  if (dif.abs() < 0.01 || restantes.isEmpty) {
    s.fecharDia(key, null, hoje);
    if (context.mounted) {
      aviso(
          context,
          restantes.isEmpty && dif.abs() >= 0.01
              ? 'Dia fechado. Não há mais dias de trabalho no mês para redistribuir.'
              : 'Dia fechado.');
    }
    return;
  }

  final passou = dif > 0;
  final n = restantes.length;
  final igual = s.simular(key, ModoAjuste.igual, hoje);
  final prop = s.simular(key, ModoAjuste.proporcional, hoje);
  String faixa(Map<String, double> m) {
    final v = m.values.toList()..sort();
    if (v.isEmpty) return '';
    if ((v.last - v.first).abs() < 0.5) return '${brl(v.first)} por dia';
    return '${brl(v.first)} a ${brl(v.last)} por dia';
  }

  final escolha = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Fechar ${dataCurta(data)}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              passou
                  ? 'Você passou ${brl(dif)} da meta do dia. Quer usar esse extra para aliviar os $n dias restantes?'
                  : 'Você ficou ${brl(-dif)} abaixo da meta do dia. Como quer compensar nos $n dias restantes?',
            ),
            const SizedBox(height: 14),
            _Opcao(
              icone: Icons.balance,
              titulo: passou ? 'Diluir igualmente' : 'Dividir igualmente',
              detalhe: 'Cada dia restante ${passou ? 'diminui' : 'aumenta'} o mesmo valor.\n${faixa(igual)}',
              onTap: () => Navigator.pop(ctx, 'igual'),
            ),
            const SizedBox(height: 8),
            _Opcao(
              icone: Icons.percent,
              titulo: 'Proporcional',
              detalhe:
                  'Dias com meta maior (sexta, sábado) ${passou ? 'diminuem' : 'aumentam'} mais.\n${faixa(prop)}',
              onTap: () => Navigator.pop(ctx, 'prop'),
            ),
            const SizedBox(height: 8),
            _Opcao(
              icone: Icons.block,
              titulo: 'Não ajustar',
              detalhe: 'Só fecha o dia e mantém as metas como estão.',
              onTap: () => Navigator.pop(ctx, 'nao'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
      ],
    ),
  );
  if (escolha == null) return;
  switch (escolha) {
    case 'igual':
      s.fecharDia(key, ModoAjuste.igual, hoje);
      break;
    case 'prop':
      s.fecharDia(key, ModoAjuste.proporcional, hoje);
      break;
    default:
      s.fecharDia(key, null, hoje);
  }
  if (context.mounted) aviso(context, 'Dia fechado e metas atualizadas.');
}

class _Opcao extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String detalhe;
  final VoidCallback onTap;
  const _Opcao(
      {required this.icone,
      required this.titulo,
      required this.detalhe,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            border: Border.all(color: Colors.white24),
            borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Icon(icone, color: kVerde),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(detalhe,
                      style: const TextStyle(fontSize: 12, color: Colors.white60)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
