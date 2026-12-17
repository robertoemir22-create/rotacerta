import 'package:flutter/material.dart';

import 'logic.dart';
import 'store.dart';
import 'ui.dart';

class PageMetas extends StatelessWidget {
  final AppState s;
  const PageMetas(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();
    final c = s.cfg;
    final acum = s.acumuladoMes(hoje);
    final pct = c.metaMes > 0 ? acum / c.metaMes : 0.0;
    final restantes = s.diasRestantes(hoje);
    final nec = s.necessarioPorDia(hoje);
    final metas = s.metasDoMes(hoje);
    final base = metasBase(c, hoje);
    final chaves = metas.keys.toList()..sort();
    final temAjuste = s.overrides.keys.any(metas.containsKey);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(nomeMes(hoje),
            style: const TextStyle(fontSize: 14, color: Colors.white54)),
        const SizedBox(height: 4),
        const Text('Metas',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Bloco(
          titulo: 'META DO MÊS',
          filhos: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(brl(acum),
                        style: const TextStyle(
                            fontSize: 32, fontWeight: FontWeight.w900)),
                  ),
                ),
                Text('de ${brl(c.metaMes)}',
                    style: const TextStyle(color: Colors.white60)),
              ],
            ),
            const SizedBox(height: 10),
            Barra(pct, cor: pct >= 1 ? kVerde : kAzul),
            const SizedBox(height: 10),
            LinhaValor('Ganhos brutos no mês', brl(s.ganhosMes(hoje))),
            LinhaValor('Despesas no mês', brl(s.despesasMes(hoje)),
                cor: kVermelho),
            LinhaValor('Km rodados no mês', num2(s.kmMes(hoje), 0)),
            const Divider(height: 22),
            LinhaValor('Dias de trabalho restantes', '${restantes.length}'),
            LinhaValor(
                'Precisa fazer por dia', restantes.isEmpty ? '—' : brl(nec),
                forte: true, cor: kVerde),
          ],
        ),
        const SizedBox(height: 12),
        Bloco(
          titulo: 'CONFIGURAR',
          filhos: [
            TileNumero(
              titulo: 'Meta do mês',
              valor: c.metaMes,
              formato: brl,
              sufixo: 'R\$',
              onChanged: (v) {
                c.metaMes = v;
                s.overrides.clear();
                s.mudou();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Meta sobre o lucro líquido'),
              subtitle: Text(c.metaLiquida
                  ? 'Conta só o que sobra depois das despesas.'
                  : 'Conta o ganho bruto, sem descontar despesas.'),
              value: c.metaLiquida,
              onChanged: (v) {
                c.metaLiquida = v;
                s.mudou();
              },
            ),
            const SizedBox(height: 6),
            const Text('Dias que você trabalha',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < 7; i++)
                  FilterChip(
                    label: Text(diasLongos[i].substring(0, 3)),
                    selected: c.diasTrabalho[i],
                    onSelected: (v) {
                      c.diasTrabalho[i] = v;
                      s.overrides.clear();
                      s.mudou();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Peso de cada dia na meta',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const Text(
                'Dias mais fortes (sexta, sábado) recebem uma meta maior.',
                style: TextStyle(fontSize: 12, color: Colors.white54)),
            for (var i = 0; i < 7; i++)
              if (c.diasTrabalho[i])
                Row(
                  children: [
                    SizedBox(
                        width: 70,
                        child: Text(diasLongos[i].substring(0, 3))),
                    Expanded(
                      child: Slider(
                        min: 0.5,
                        max: 2,
                        divisions: 6,
                        value: c.pesoDia[i].clamp(0.5, 2.0).toDouble(),
                        label: '${num2(c.pesoDia[i], 2)}x',
                        onChanged: (v) {
                          c.pesoDia[i] = v;
                          s.mudou();
                        },
                        onChangeEnd: (_) {
                          s.overrides.clear();
                          s.mudou();
                        },
                      ),
                    ),
                    SizedBox(
                        width: 42,
                        child: Text('${num2(c.pesoDia[i], 1)}x',
                            textAlign: TextAlign.end)),
                  ],
                ),
          ],
        ),
        const SizedBox(height: 12),
        Bloco(
          titulo: 'META DE CADA DIA',
          filhos: [
            if (chaves.isEmpty)
              const Text('Marque ao menos um dia de trabalho.'),
            for (final k in chaves)
              _LinhaDia(
                  s: s,
                  k: k,
                  meta: metas[k]!,
                  original: base[k] ?? metas[k]!,
                  hoje: hoje),
            if (temAjuste) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  s.zerarAjustes();
                  aviso(context, 'Metas voltaram ao valor original.');
                },
                icon: const Icon(Icons.restart_alt),
                label: const Text('Desfazer todos os ajustes'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _LinhaDia extends StatelessWidget {
  final AppState s;
  final String k;
  final double meta;
  final double original;
  final DateTime hoje;
  const _LinhaDia(
      {required this.s,
      required this.k,
      required this.meta,
      required this.original,
      required this.hoje});

  @override
  Widget build(BuildContext context) {
    final d = parseKey(k);
    final fechado = s.fechados.contains(k);
    final ehHoje = dateKey(hoje) == k;
    final res = s.resultado(k);
    final mudou = (meta - original).abs() > 0.5;
    final bateu = fechado && res >= meta - 0.01;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: fechado
                ? Icon(bateu ? Icons.check_circle : Icons.cancel,
                    size: 20, color: bateu ? kVerde : kAmarelo)
                : Icon(ehHoje ? Icons.today : Icons.circle_outlined,
                    size: 20, color: ehHoje ? kAzul : Colors.white30),
          ),
          Expanded(
            child: Text(
              dataCurta(d),
              style: TextStyle(
                  fontWeight: ehHoje ? FontWeight.w800 : FontWeight.w400,
                  color: fechado ? Colors.white54 : null),
            ),
          ),
          if (fechado)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(brl(res),
                  style: TextStyle(
                      color: bateu ? kVerde : kAmarelo,
                      fontWeight: FontWeight.w600)),
            ),
          if (mudou)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(meta > original ? Icons.trending_up : Icons.trending_down,
                  size: 16, color: meta > original ? kAmarelo : kVerde),
            ),
          Text(brl(meta), style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
