import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../game/missions.dart';
import 'widgets.dart';

class MissionsScreen extends StatelessWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Misiuni'),
          bottom: const TabBar(
            indicatorColor: gold,
            labelColor: gold,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'Zilnice'),
              Tab(text: 'Realizări'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _MissionList(daily: true),
            _MissionList(daily: false),
          ],
        ),
      ),
    );
  }
}

class _MissionList extends StatelessWidget {
  final bool daily;

  const _MissionList({required this.daily});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final defs = daily ? dailyMissions : achievements;

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: defs.length + (daily ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (daily && index == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              'Misiunile zilnice se resetează la miezul nopții.',
              style: TextStyle(fontSize: 12, color: Colors.white54),
              textAlign: TextAlign.center,
            ),
          );
        }
        final def = defs[daily ? index - 1 : index];
        final value =
            daily ? store.dailyValue(def.counterKey) : store.missionValue(def.counterKey);
        final claimed = store.isClaimed(def, daily: daily);
        final claimable = store.canClaim(def, daily: daily);
        final progress = (value / def.target).clamp(0.0, 1.0);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: deepNavy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(def.emoji, style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(def.title,
                          style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: const Color(0xFF37415A),
                          valueColor: AlwaysStoppedAnimation(
                              claimed ? Colors.white38 : gold),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${value.clamp(0, def.target)}/${def.target}',
                        style:
                            const TextStyle(fontSize: 11, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (claimed)
                  const Icon(Icons.check_circle, color: Color(0xFF4CAF50))
                else
                  FilledButton(
                    onPressed: !claimable
                        ? null
                        : () async {
                            final ok = await context
                                .read<PlayerStore>()
                                .claimMission(def, daily: daily);
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        '${def.emoji} +${def.rewardCoins} 🪙 — ${def.title}')),
                              );
                            }
                          },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    child: Text('🪙 ${def.rewardCoins}',
                        style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
