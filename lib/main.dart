import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/player_store.dart';
import 'data/species_repo.dart';
import 'game/spawn_engine.dart';
import 'ui/map_screen.dart';
import 'ui/starter_screen.dart';
import 'ui/widgets.dart';

void main() {
  runApp(const KantoGoApp());
}

class KantoGoApp extends StatelessWidget {
  const KantoGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerStore()),
        ChangeNotifierProvider(create: (_) => SpawnEngine()),
      ],
      child: MaterialApp(
        title: 'KantoGO',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: deepNavy,
          cardColor: panelNavy,
          colorScheme: const ColorScheme.dark(
            primary: pokeRed,
            secondary: gold,
            surface: panelNavy,
          ),
          cardTheme: const CardThemeData(color: panelNavy),
          appBarTheme: const AppBarTheme(backgroundColor: deepNavy),
          useMaterial3: true,
        ),
        home: const RootGate(),
      ),
    );
  }
}

/// Încarcă datele și decide primul ecran: alegerea starterului sau harta.
class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  late final Future<void> _bootstrap;

  @override
  void initState() {
    super.initState();
    _bootstrap = _init();
  }

  Future<void> _init() async {
    await SpeciesRepo.load();
    if (!mounted) return;
    await context.read<PlayerStore>().load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _bootstrap,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final store = context.watch<PlayerStore>();
        return store.hasStarter ? const MapScreen() : const StarterScreen();
      },
    );
  }
}
