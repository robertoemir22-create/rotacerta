import 'package:flutter/material.dart';

import 'page_ajustes.dart';
import 'page_custos.dart';
import 'page_hoje.dart';
import 'page_metas.dart';
import 'page_ofertas.dart';
import 'store.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RotaCertaApp());
}

class RotaCertaApp extends StatefulWidget {
  const RotaCertaApp({super.key});

  @override
  State<RotaCertaApp> createState() => _RotaCertaAppState();
}

class _RotaCertaAppState extends State<RotaCertaApp> {
  final AppState s = AppState();

  @override
  void initState() {
    super.initState();
    s.carregar();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RotaCerta',
      debugShowCheckedModeBanner: false,
      theme: temaApp(),
      home: ListenableBuilder(
        listenable: s,
        builder: (context, _) =>
            s.carregado ? Casca(s) : const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
    );
  }
}

class Casca extends StatefulWidget {
  final AppState s;
  const Casca(this.s, {super.key});

  @override
  State<Casca> createState() => _CascaState();
}

class _CascaState extends State<Casca> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final paginas = <Widget>[
      PageHoje(s),
      PageOfertas(s),
      PageMetas(s),
      PageCustos(s),
      PageAjustes(s),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _i, children: paginas)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Hoje'),
          NavigationDestination(icon: Icon(Icons.traffic_outlined), selectedIcon: Icon(Icons.traffic), label: 'Corridas'),
          NavigationDestination(icon: Icon(Icons.flag_outlined), selectedIcon: Icon(Icons.flag), label: 'Metas'),
          NavigationDestination(icon: Icon(Icons.local_gas_station_outlined), selectedIcon: Icon(Icons.local_gas_station), label: 'Custos'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Ajustes'),
        ],
      ),
    );
  }
}
