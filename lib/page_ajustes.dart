import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'native.dart';
import 'store.dart';
import 'ui.dart';

class PageAjustes extends StatelessWidget {
  final AppState s;
  const PageAjustes(this.s, {super.key});

  static const _rotulosVoz = {
    'valor': 'Valor da corrida',
    'kmValor': 'Valor por km',
    'horaValor': 'Valor por hora',
    'lucro': 'Lucro líquido',
    'nota': 'Nota do passageiro',
  };

  @override
  Widget build(BuildContext context) {
    final c = s.cfg;
    String rs(double v) => 'R\$ ${num2(v)}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const SizedBox(height: 4),
        const Text('Ajustes',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Bloco(
          titulo: 'SEMÁFORO DAS CORRIDAS',
          filhos: [
            const Text(
                'Abaixo do mínimo = vermelho. Acima do ideal = verde. No meio = amarelo.',
                style: TextStyle(fontSize: 12, color: Colors.white54)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Valor por km (R\$/km)'),
              value: c.useKm,
              onChanged: (v) {
                c.useKm = v;
                s.mudou();
              },
            ),
            if (c.useKm) ...[
              TileNumero(
                  titulo: 'Mínimo (vermelho)',
                  valor: c.minKm,
                  formato: rs,
                  onChanged: (v) {
                    c.minKm = v;
                    s.mudou();
                  }),
              TileNumero(
                  titulo: 'Ideal (verde)',
                  valor: c.idealKm,
                  formato: rs,
                  onChanged: (v) {
                    c.idealKm = v;
                    s.mudou();
                  }),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Valor por hora (R\$/h)'),
              value: c.useHora,
              onChanged: (v) {
                c.useHora = v;
                s.mudou();
              },
            ),
            if (c.useHora) ...[
              TileNumero(
                  titulo: 'Mínimo (vermelho)',
                  valor: c.minHora,
                  formato: rs,
                  onChanged: (v) {
                    c.minHora = v;
                    s.mudou();
                  }),
              TileNumero(
                  titulo: 'Ideal (verde)',
                  valor: c.idealHora,
                  formato: rs,
                  onChanged: (v) {
                    c.idealHora = v;
                    s.mudou();
                  }),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Nota do passageiro'),
              value: c.useNota,
              onChanged: (v) {
                c.useNota = v;
                s.mudou();
              },
            ),
            if (c.useNota)
              TileNumero(
                  titulo: 'Nota mínima',
                  valor: c.minNota,
                  formato: (v) => num2(v),
                  onChanged: (v) {
                    c.minNota = v;
                    s.mudou();
                  }),
          ],
        ),
        const SizedBox(height: 12),
        Bloco(
          titulo: 'CARTÃO FLUTUANTE',
          filhos: [
            Row(children: [
              const Expanded(child: Text('Posição na tela')),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'top', label: Text('Topo')),
                  ButtonSegment(value: 'bottom', label: Text('Base')),
                ],
                selected: {c.pos},
                onSelectionChanged: (v) {
                  c.pos = v.first;
                  s.mudou();
                },
              ),
            ]),
            const SizedBox(height: 8),
            _slider('Tamanho da letra', c.fontSp, 12, 28, 8,
                '${c.fontSp.toInt()}', (v) {
              c.fontSp = v;
              s.mudou();
            }),
            _slider('Transparência', c.opacity, 0.4, 1, 6,
                '${(c.opacity * 100).toInt()}%', (v) {
              c.opacity = v;
              s.mudou();
            }),
            _slider('Tempo na tela', c.durSec.toDouble(), 3, 20, 17,
                '${c.durSec}s', (v) {
              c.durSec = v.toInt();
              s.mudou();
            }),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tema escuro'),
              value: c.dark,
              onChanged: (v) {
                c.dark = v;
                s.mudou();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Modo daltônico'),
              subtitle: const Text('Azul, amarelo e rosa no lugar de verde e vermelho.'),
              value: c.daltonico,
              onChanged: (v) {
                c.daltonico = v;
                s.mudou();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar lucro líquido'),
              value: c.showLucro,
              onChanged: (v) {
                c.showLucro = v;
                s.mudou();
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar nota do passageiro'),
              value: c.showNota,
              onChanged: (v) {
                c.showNota = v;
                s.mudou();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Bloco(
          titulo: 'VOZ, SOM E PRINT',
          filhos: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Falar a oferta em voz alta'),
              value: c.voz,
              onChanged: (v) {
                c.voz = v;
                s.mudou();
              },
            ),
            if (c.voz) ...[
              const Text('Ordem da fala (arraste para mudar)',
                  style: TextStyle(fontSize: 12, color: Colors.white54)),
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                onReorder: (a, b) {
                  if (b > a) b--;
                  final x = c.vozOrdem.removeAt(a);
                  c.vozOrdem.insert(b, x);
                  s.mudou();
                },
                children: [
                  for (final k in c.vozOrdem)
                    ListTile(
                      key: ValueKey(k),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.drag_handle),
                      title: Text(_rotulosVoz[k] ?? k),
                    ),
                ],
              ),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Som diferente para cada cor'),
              value: c.sons,
              onChanged: (v) {
                c.sons = v;
                s.mudou();
              },
            ),
            if (Native.disponivel)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Print automático da oferta'),
                subtitle: const Text(
                    'Guarda uma foto da tela como prova caso o valor pago seja diferente. Precisa do Android 11 ou mais novo.'),
                value: c.print,
                onChanged: (v) {
                  c.print = v;
                  s.mudou();
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (Native.disponivel) ...[
          Bloco(
            titulo: 'APPS MONITORADOS',
            filhos: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Uber Motorista'),
                value: c.appUber,
                onChanged: (v) {
                  c.appUber = v;
                  s.mudou();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('99 Motorista'),
                value: c.app99,
                onChanged: (v) {
                  c.app99 = v;
                  s.mudou();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('inDrive'),
                value: c.appInDrive,
                onChanged: (v) {
                  c.appInDrive = v;
                  s.mudou();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Bloco(
            titulo: 'NÃO DEIXAR O CELULAR MATAR O APP',
            filhos: [
              const Text(
                  'Alguns celulares (Xiaomi, Samsung, Motorola) fecham apps em segundo plano. Libere a bateria sem restrição para o RotaCerta continuar lendo as ofertas com a Uber/99 aberta.',
                  style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Native.abrirBateria(),
                icon: const Icon(Icons.battery_charging_full),
                label: const Text('Abrir ajustes de bateria'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Native.abrirAcessibilidade(),
                icon: const Icon(Icons.accessibility_new),
                label: const Text('Abrir ajustes de acessibilidade'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _verTexto(context),
                icon: const Icon(Icons.bug_report_outlined),
                label: const Text('Ver texto da última tela lida'),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Bloco(
          titulo: 'MENSAGENS PRONTAS',
          filhos: [
            for (var i = 0; i < c.mensagens.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(c.mensagens[i]),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    c.mensagens.removeAt(i);
                    s.mudou();
                  },
                ),
                onTap: () => _editarMsg(context, i),
              ),
            TextButton.icon(
              onPressed: () => _editarMsg(context, -1),
              icon: const Icon(Icons.add),
              label: const Text('Nova mensagem'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Center(
          child: Text('RotaCerta 1.0 • gratuito, sem anúncios, dados só no seu celular',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.white38)),
        ),
      ],
    );
  }

  Widget _slider(String rot, double v, double min, double max, int div,
      String txt, void Function(double) on) {
    return Row(children: [
      SizedBox(width: 120, child: Text(rot)),
      Expanded(
          child: Slider(
              value: v.clamp(min, max).toDouble(),
              min: min,
              max: max,
              divisions: div,
              onChanged: on)),
      SizedBox(width: 44, child: Text(txt, textAlign: TextAlign.end)),
    ]);
  }

  /// Diagnostico: mostra o que o app leu da ultima tela da Uber/99.
  /// Se o semaforo nao aparecer, esse texto permite calibrar a leitura.
  Future<void> _verTexto(BuildContext context) async {
    final t = await Native.ultimoTexto();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Última tela lida'),
        content: SingleChildScrollView(
          child: SelectableText(t.isEmpty
              ? 'Nada lido ainda. Abra a Uber/99 como motorista, espere uma corrida tocar e volte aqui.'
              : t),
        ),
        actions: [
          if (t.isNotEmpty)
            TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: t));
                  Navigator.pop(ctx);
                  aviso(context, 'Texto copiado.');
                },
                child: const Text('Copiar')),
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
        ],
      ),
    );
  }

  Future<void> _editarMsg(BuildContext context, int i) async {
    final ctl = TextEditingController(text: i >= 0 ? s.cfg.mensagens[i] : '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mensagem pronta'),
        content: TextField(controller: ctl, autofocus: true, maxLines: 3),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salvar')),
        ],
      ),
    );
    if (ok != true || ctl.text.trim().isEmpty) return;
    if (i >= 0) {
      s.cfg.mensagens[i] = ctl.text.trim();
    } else {
      s.cfg.mensagens.add(ctl.text.trim());
    }
    s.mudou();
  }
}
