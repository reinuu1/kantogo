import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../game/campaign.dart';
import 'encounter_screen.dart';
import 'widgets.dart';

/// Harta campaniei: drum șerpuit de niveluri (stil Monster Legends),
/// cu stele, boși și recompense. Nivelul 1 e jos — urci spre glorie.
class CampaignScreen extends StatelessWidget {
  const CampaignScreen({super.key});

  static const double _rowHeight = 104;

  /// Poziția orizontală a nodului (fracție 0..1) — drumul șerpuiește.
  static double _xFraction(int id) => 0.5 + 0.34 * sin(id * 1.05);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final levels = Campaign.levels;

    return Scaffold(
      appBar: AppBar(
        title: Text('Campania  ★ ${store.campaignTotalStars}/${Campaign.totalLevels * 3}'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E3A2F), Color(0xFF16233A), deepNavy],
          ),
        ),
        child: ListView.builder(
          reverse: true, // nivelul 1 jos, ca pe hărțile de aventură
          itemCount: levels.length,
          itemBuilder: (context, index) {
            final level = levels[index];
            final stars = store.campaignStars(level.id);
            final unlocked = store.campaignUnlocked(level.id);
            final isNext = unlocked && stars == 0;
            return SizedBox(
              height: _rowHeight,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final x = _xFraction(level.id) * w;
                  final nextX = level.id < Campaign.totalLevels
                      ? _xFraction(level.id + 1) * w
                      : x;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Drumul către nivelul următor (deasupra, în listă inversată)
                      if (level.id < Campaign.totalLevels)
                        CustomPaint(
                          size: Size(w, _rowHeight),
                          painter: _PathPainter(
                            fromX: x,
                            toX: nextX,
                            cleared: stars > 0,
                          ),
                        ),
                      Positioned(
                        left: x - (level.isBoss ? 40 : 33),
                        top: _rowHeight / 2 - (level.isBoss ? 40 : 33),
                        child: _LevelNode(
                          level: level,
                          stars: stars,
                          unlocked: unlocked,
                          isNext: isNext,
                          onTap: () => _openLevel(context, level, stars, unlocked),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  void _openLevel(
      BuildContext context, CampaignLevel level, int stars, bool unlocked) {
    if (!unlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Treci mai întâi de nivelul ${level.id - 1}!')),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _LevelSheet(level: level, stars: stars),
    );
  }
}

class _PathPainter extends CustomPainter {
  final double fromX;
  final double toX;
  final bool cleared;

  _PathPainter({required this.fromX, required this.toX, required this.cleared});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = cleared ? gold.withOpacity(0.75) : Colors.white24
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(fromX, size.height / 2)
      ..quadraticBezierTo(
        (fromX + toX) / 2,
        -size.height / 4,
        toX,
        -size.height / 2,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PathPainter oldDelegate) =>
      oldDelegate.cleared != cleared ||
      oldDelegate.fromX != fromX ||
      oldDelegate.toX != toX;
}

class _LevelNode extends StatelessWidget {
  final CampaignLevel level;
  final int stars;
  final bool unlocked;
  final bool isNext;
  final VoidCallback onTap;

  const _LevelNode({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.isNext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final size = level.isBoss ? 66.0 : 54.0;
    final cleared = stars > 0;
    final baseColor = cleared
        ? const Color(0xFF4CAF50)
        : isNext
            ? gold
            : const Color(0xFF546E7A);

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size + 14,
            height: size + 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [baseColor.withOpacity(0.9), baseColor.withOpacity(0.55)],
              ),
              border: Border.all(
                color: isNext ? Colors.white : Colors.black38,
                width: isNext ? 3 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isNext ? gold.withOpacity(0.6) : Colors.black45,
                  blurRadius: isNext ? 14 : 6,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: unlocked
                ? Image.network(
                    level.species.spriteUrl,
                    width: size,
                    height: size,
                    filterQuality: FilterQuality.none,
                  )
                : Icon(Icons.lock, color: Colors.white60, size: size * 0.5),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= 3; i++)
                Icon(
                  Icons.star,
                  size: 13,
                  color: i <= stars ? gold : Colors.white24,
                ),
            ],
          ),
          Text(
            level.isBoss ? '👑 ${level.id}' : '${level.id}',
            style: GoogleFonts.nunito(
                fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _LevelSheet extends StatelessWidget {
  final CampaignLevel level;
  final int stars;

  const _LevelSheet({required this.level, required this.stars});

  @override
  Widget build(BuildContext context) {
    final color = typeColor(level.species.primaryType);
    return Container(
      decoration: BoxDecoration(
        color: panelNavy,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            level.isBoss ? '👑 ${level.title}' : level.title,
            style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= 3; i++)
                Icon(Icons.star,
                    size: 20, color: i <= stars ? gold : Colors.white24),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [color.withOpacity(0.5), Colors.transparent],
                  ),
                ),
              ),
              Image.network(level.species.artworkUrl, width: 105, height: 105),
            ],
          ),
          Text('${level.species.name}  •  Nv. ${level.level}',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 10),
          Text(
            stars == 0
                ? 'Recompense: +${level.rewardCoins} 🪙, +${level.firstClearBalls} ⚪, '
                    '+${level.firstClearBerries} 🍓, +${level.rewardXp} XP'
                : 'Replay: +${level.rewardCoins ~/ 2} 🪙, +${level.rewardXp} XP',
            style: const TextStyle(fontSize: 12, color: Colors.white70),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          const Text(
            'Termină cu HP peste 65% pentru 3 stele!',
            style: TextStyle(fontSize: 11, color: Colors.white38),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EncounterScreen(campaignLevel: level),
                  ),
                );
              },
              icon: const Icon(Icons.sports_mma, size: 18),
              label: Text(stars == 0 ? 'Luptă!' : 'Luptă din nou'),
            ),
          ),
        ],
      ),
    );
  }
}
