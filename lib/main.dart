import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'data/cloud.dart';
import 'data/player_store.dart';
import 'data/species_repo.dart';
import 'game/spawn_engine.dart';
import 'ui/battle_fx.dart';
import 'ui/map_screen.dart';
import 'ui/starter_screen.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Cloud.instance.init();
  runApp(const KantoGoApp());
}

class KantoGoApp extends StatelessWidget {
  const KantoGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerStore()),
        ChangeNotifierProvider(create: (_) => SpawnEngine()),
      ],
      child: MaterialApp(
        title: 'KantoGO',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: deepNavy,
          colorScheme: const ColorScheme.dark(
            primary: pokeRed,
            secondary: gold,
            surface: panelNavy,
          ),
          textTheme: textTheme,
          cardTheme: CardThemeData(
            color: panelNavy,
            elevation: 3,
            shadowColor: Colors.black45,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          appBarTheme: AppBarTheme(
            backgroundColor: deepNavy,
            centerTitle: true,
            titleTextStyle: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              side: const BorderSide(color: Colors.white38),
              textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w700),
            ),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: pokeRed,
            foregroundColor: Colors.white,
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: panelNavy,
            contentTextStyle: GoogleFonts.nunito(color: Colors.white),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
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
          return const _SplashScreen();
        }
        final store = context.watch<PlayerStore>();
        return store.hasStarter ? const MapScreen() : const StarterScreen();
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A3550), deepNavy],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const PokeballWidget(size: 84),
              const SizedBox(height: 20),
              Text(
                'KantoGO',
                style: GoogleFonts.nunito(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Prinde-i în lumea reală',
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 3, color: gold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
