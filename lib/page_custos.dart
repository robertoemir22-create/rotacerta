import 'package:flutter/material.dart';

import 'store.dart';
import 'ui.dart';

class PageCustos extends StatelessWidget {
  final AppState s;
  const PageCustos(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = s.cfg;
    String km(double v) => '${num2(v)} /km';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const SizedBox(height: 4),
        const Text('Custos',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Bloco(
          titulo: 'QUANTO CUSTA RODAR',
          filhos: [
            Row(children: [
              Metrica('Combustível', 'R\$ ${num2(c.custoCombustivelKm)}/km'),
              Metrica('Manutenção', 'R\$ ${num2(c.manutencaoKm)}/km'),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Metrica('Fixo por km', 'R\$ ${num2(c.fixoPorKm)}/km'),
              Metrica('Custo total', 'R\$ ${num2(c.custoTotalKm)}/km',
                  cor: kAmarelo),
            ]),
            const Divider(height: 26),
            LinhaValor('Gasto fixo total no mês', brl(c.fixoMes), forte: true),
            LinhaValor('Gasto fixo por dia trabalhado', brl(c.fixoPorDia)),
            LinhaValor('Dias trabalhados por mês',
                num2(c.diasTrabalhoNoMes, 1)),
            LinhaValor('Km estimados por mês', num2(c.kmMes, 0)),
            const SizedBox(height: 6),
            const Text(
              'Qualquer corrida que pague menos que o custo total por km dá prejuízo.',
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Bloco(
          titulo: 'VEÍCULO E COMBUSTÍVEL',
          filhos: [
            TileNumero(
              titulo: 'Preço do combustível',
              subtitulo: 'Por litro',
              valor: c.precoCombustivel,
              formato: brl,
              sufixo: 'R\$/L',
              onChanged: (v) {
                c.precoCombustivel = v;
                s.mudou();
              },
            ),
            TileNumero(
              titulo: 'Consumo médio',
              subtitulo: 'Quilômetros por litro',
              valor: c.consumoKmL,
              formato: (v) => '${num2(v, 1)} km/l',
              sufixo: 'km/l',
              onChanged: (v) {
                c.consumoKmL = v;
                s.mudou();
              },
            ),
            TileNumero(
              titulo: 'Manutenção e desgaste',
              subtitulo: 'Óleo, pneus, freios, peças (por km)',
              valor: c.manutencaoKm,
              formato: km,
              sufixo: 'R\$/km',
              onChanged: (v) {
                c.manutencaoKm = v;
                s.mudou();
              },
            ),
            TileNumero(
              titulo: 'Km rodados por dia trabalhado',
              subtitulo: 'Usado para ratear o custo fixo por km',
              valor: c.kmPorDia.toDouble(),
              formato: (v) => '${v.toInt()} km',
              sufixo: 'km',
              onChanged: (v) {
                c.kmPorDia = v.toInt();
                s.mudou();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Bloco(
          titulo: 'GASTOS FIXOS DO MÊS',
          filhos: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: true,
                    label: Text('Financiado / alugado'),
                    icon: Icon(Icons.account_balance)),
                ButtonSegment(
                    value: false,
                    label: Text('Próprio'),
                    icon: Icon(Icons.directions_car)),
              ],
              selected: {c.veiculoFinanciado},
              onSelectionChanged: (v) {
                c.veiculoFinanciado = v.first;
                if (!c.veiculoFinanciado) c.parcelaMes = 0;
                s.mudou();
              },
            ),
            if (c.veiculoFinanciado)
              TileNumero(
                titulo: 'Parcela do financiamento / aluguel',
                valor: c.parcelaMes,
                formato: brl,
                sufixo: 'R\$',
                onChanged: (v) {
                  c.parcelaMes = v;
                  s.mudou();
                },
              ),
            TileNumero(
              titulo: 'Seguro',
              subtitulo: 'Valor por mês',
              valor: c.seguroMes,
              formato: brl,
              sufixo: 'R\$',
              onChanged: (v) {
                c.seguroMes = v;
                s.mudou();
              },
            ),
            TileNumero(
              titulo: 'IPVA e licenciamento',
              subtitulo: 'Total do ano ÷ 12',
              valor: c.ipvaMes,
              formato: brl,
              sufixo: 'R\$',
              onChanged: (v) {
                c.ipvaMes = v;
                s.mudou();
              },
            ),
            TileNumero(
              titulo: 'Outros fixos',
              subtitulo: 'Plano de celular, lavagem, contador, MEI...',
              valor: c.outrosFixosMes,
              formato: brl,
              sufixo: 'R\$',
              onChanged: (v) {
                c.outrosFixosMes = v;
                s.mudou();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Descontar o fixo no lucro de cada corrida'),
              subtitle: const Text(
                  'Desligado: o cartão da corrida desconta só combustível e manutenção.'),
              value: c.incluirFixoNaCorrida,
              onChanged: (v) {
                c.incluirFixoNaCorrida = v;
                s.mudou();
              },
            ),
          ],
        ),
      ],
    );
  }
}
