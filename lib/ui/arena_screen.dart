import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/cloud.dart';
import '../data/player_store.dart';
import '../data/species_repo.dart';
import '../game/arena.dart';
import 'encounter_screen.dart';
import 'profile_screen.dart';
import 'widgets.dart';

Color rankColor(String rank) {
  switch (rank) {
    case 'Bronz':
      return const Color(0xFFCD7F32);
    case 'Argint':
      return const Color(0xFFB0BEC5);
    case 'Aur':
      return gold;
    case 'Platină':
      return const Color(0xFF80DEEA);
    default:
      return const Color(0xFFB388FF); // Master
  }
}

class ArenaScreen extends StatefulWidget {
  const ArenaScreen({super.key});

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen> {
  List<LeaderEntry> _leaders = [];
  bool _loadingLeaders = true;
  bool _findingOpponent = false;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    final leaders = await Cloud.instance.topPlayers();
    if (mounted) {
      setState(() {
        _leaders = leaders;
        _loadingLeaders = false;
      });
    }
  }

  void _fightAi() {
    final store = context.read<PlayerStore>();
    final challenge = generateChallenge(
      playerLevel: store.battleCreature!.level,
      rating: store.profile.arenaRating,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EncounterScreen(arena: challenge)),
    );
  }

  Future<void> _fightRealPlayer() async {
    if (!Cloud.instance.signedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Conectează-te în Profil ca să lupți cu jucători reali!')),
      );
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
      return;
    }
    setState(() => _findingOpponent = true);
    final opponent = await Cloud.instance.findOpponent();
    if (!mounted) return;
    setState(() => _findingOpponent = false);

    if (opponent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Niciun adversar disponibil încă — invită-ți prietenii în joc!')),
      );
      return;
    }
    final challenge = ArenaChallenge(
      trainerName: opponent.name,
      species: SpeciesRepo.instance.byId(opponent.creatureSpeciesId!),
      level: opponent.creatureLevel,
    );
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => EncounterScreen(arena: challenge)))
        .then((_) => _loadLeaderboard());
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final profile = store.profile;
    final rank = store.rankName;
    final color = rankColor(rank);
    final nextAt = store.nextRankAt;
    final canFight = store.battleCreature != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Arena')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // Emblema de rank
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  colors: [color.withOpacity(0.35), panelNavy],
                ),
                border: Border.all(color: color, width: 2),
              ),
              child: Row(
                children: [
                  Icon(Icons.emoji_events, size: 42, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rank,
                            style: GoogleFonts.nunito(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: color)),
                        Text(
                            '${profile.arenaRating} pct  •  ${profile.arenaWins}V / ${profile.arenaLosses}Î',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white70)),
                        if (nextAt != null) ...[
                          const SizedBox(height: 6),
                          HpBar(fraction: profile.arenaRating / nextAt),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: canFight ? _fightAi : null,
                    icon: const Icon(Icons.smart_toy, size: 18),
                    label: const Text('Antrenori AI'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: gold, foregroundColor: deepNavy),
                    onPressed:
                        canFight && !_findingOpponent ? _fightRealPlayer : null,
                    icon: _findingOpponent
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: deepNavy),
                          )
                        : const Icon(Icons.public, size: 18),
                    label: const Text('PVP Real'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Leaderboard global
            Align(
              alignment: Alignment.centerLeft,
              child: Text('🌍 Clasament global',
                  style:
                      GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _loadingLeaders
                  ? const Center(child: CircularProgressIndicator())
                  : _leaders.isEmpty
                      ? const Center(
                          child: Text(
                            'Clasamentul e gol — conectează-te în Profil\nși fii primul înscris!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Colors.white54),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _leaders.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final entry = _leaders[index];
                            final isMe = entry.uid == Cloud.instance.user?.uid;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? gold.withOpacity(0.15)
                                    : panelNavy,
                                borderRadius: BorderRadius.circular(12),
                                border: isMe
                                    ? Border.all(color: gold.withOpacity(0.6))
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 28,
                                    child: Text(
                                      index == 0
                                          ? '🥇'
                                          : index == 1
                                              ? '🥈'
                                              : index == 2
                                                  ? '🥉'
                                                  : '${index + 1}',
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      '${entry.name}${isMe ? ' (tu)' : ''}',
                                      style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13),
                                    ),
                                  ),
                                  Text('Lv ${entry.trainerLevel}',
                                      style: const TextStyle(
                                          fontSize: 11, color: Colors.white54)),
                                  const SizedBox(width: 10),
                                  Text('${entry.rating} pct',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: gold,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
