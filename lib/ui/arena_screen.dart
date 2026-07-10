import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../game/arena.dart';
import 'encounter_screen.dart';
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

class ArenaScreen extends StatelessWidget {
  const ArenaScreen({super.key});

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
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Emblema de rank
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withOpacity(0.35), panelNavy],
                ),
                border: Border.all(color: color, width: 2),
                boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 16)],
              ),
              child: Column(
                children: [
                  Icon(Icons.emoji_events, size: 54, color: color),
                  const SizedBox(height: 6),
                  Text(rank,
                      style: GoogleFonts.nunito(
                          fontSize: 26, fontWeight: FontWeight.w900, color: color)),
                  Text('${profile.arenaRating} puncte',
                      style: const TextStyle(fontSize: 14, color: Colors.white70)),
                  if (nextAt != null) ...[
                    const SizedBox(height: 10),
                    HpBar(fraction: profile.arenaRating / nextAt),
                    const SizedBox(height: 4),
                    Text('Următorul rank la $nextAt puncte',
                        style:
                            const TextStyle(fontSize: 11, color: Colors.white54)),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Ai atins rangul suprem! 👑',
                          style: TextStyle(fontSize: 12, color: Colors.white70)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _statCard('Victorii', '${profile.arenaWins}',
                      const Color(0xFF4CAF50)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard('Înfrângeri', '${profile.arenaLosses}',
                      const Color(0xFFF44336)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    'Win rate',
                    profile.arenaWins + profile.arenaLosses == 0
                        ? '—'
                        : '${(profile.arenaWins * 100 / (profile.arenaWins + profile.arenaLosses)).round()}%',
                    gold,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Text(
              'Victorie: +25 puncte, +25 🪙, +60 XP\nÎnfrângere: −10 puncte. Fuga = înfrângere.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: !canFight
                    ? null
                    : () {
                        final store = context.read<PlayerStore>();
                        final challenge = generateChallenge(
                          playerLevel: store.battleCreature!.level,
                          rating: store.profile.arenaRating,
                        );
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EncounterScreen(arena: challenge),
                          ),
                        );
                      },
                icon: const Icon(Icons.sports_mma),
                label: const Text('Provoacă un adversar!'),
              ),
            ),
            if (!canFight)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Ai nevoie de o creatură ca să lupți.',
                    style: TextStyle(fontSize: 12, color: Colors.white54)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: panelNavy,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(value,
              style: GoogleFonts.nunito(
                  fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white54)),
        ],
      ),
    );
  }
}
