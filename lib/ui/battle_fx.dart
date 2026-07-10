import 'dart:math';

import 'package:flutter/material.dart';

import '../data/models.dart';

/// Stilul de particule al unui tip de atac.
class FxStyle {
  final List<Color> colors;
  final double gravity; // negativ = particulele urcă (foc), pozitiv = cad (apă)
  final bool sparks; // linii electrice în loc de cercuri

  const FxStyle(this.colors, {this.gravity = 0, this.sparks = false});
}

FxStyle fxStyleFor(CreatureType type) {
  switch (type) {
    case CreatureType.fire:
      return const FxStyle(
        [Color(0xFFFF6D00), Color(0xFFFF3D00), Color(0xFFFFAB40), Color(0xFFFFD180)],
        gravity: -120,
      );
    case CreatureType.water:
      return const FxStyle(
        [Color(0xFF40C4FF), Color(0xFF2979FF), Color(0xFF80D8FF)],
        gravity: 260,
      );
    case CreatureType.grass:
      return const FxStyle(
        [Color(0xFF69F0AE), Color(0xFF00C853), Color(0xFFB2FF59)],
        gravity: 80,
      );
    case CreatureType.electric:
      return const FxStyle(
        [Color(0xFFFFEA00), Color(0xFFFFFF8D), Colors.white],
        sparks: true,
      );
    case CreatureType.ghost:
      return const FxStyle(
        [Color(0xFF7C4DFF), Color(0xFFB388FF), Color(0xFF651FFF)],
        gravity: -60,
      );
    case CreatureType.poison:
      return const FxStyle(
        [Color(0xFFAA00FF), Color(0xFFE040FB), Color(0xFF6A1B9A)],
        gravity: 40,
      );
    case CreatureType.flying:
      return const FxStyle(
        [Colors.white, Color(0xFFB3E5FC), Color(0xFFE1F5FE)],
        gravity: -30,
      );
    case CreatureType.ground:
      return const FxStyle(
        [Color(0xFFBCAAA4), Color(0xFF8D6E63), Color(0xFFA1887F)],
        gravity: 320,
      );
    case CreatureType.rock:
      return const FxStyle(
        [Color(0xFF90A4AE), Color(0xFF607D8B), Color(0xFFB0BEC5)],
        gravity: 320,
      );
    case CreatureType.bug:
      return const FxStyle(
        [Color(0xFFAEEA00), Color(0xFF64DD17), Color(0xFFEEFF41)],
        gravity: 50,
      );
    case CreatureType.psychic:
      return const FxStyle(
        [Color(0xFFFF4081), Color(0xFFF8BBD0), Color(0xFFE91E63)],
        gravity: -40,
      );
    case CreatureType.ice:
      return const FxStyle(
        [Color(0xFF84FFFF), Color(0xFF18FFFF), Colors.white],
        gravity: 200,
      );
    case CreatureType.fighting:
      return const FxStyle(
        [Color(0xFFFF5252), Color(0xFFFF8A80), Color(0xFFD50000)],
      );
    case CreatureType.dragon:
      return const FxStyle(
        [Color(0xFF536DFE), Color(0xFF8C9EFF), Color(0xFF3D5AFE)],
        gravity: -50,
      );
    case CreatureType.normal:
      return const FxStyle([Colors.white, Color(0xFFE0E0E0), Color(0xFFFFF59D)]);
  }
}

class _Particle {
  final Offset velocity;
  final double size;
  final Color color;
  final double angle;

  _Particle(this.velocity, this.size, this.color, this.angle);
}

/// O explozie de particule care se joacă o singură dată la punctul de impact.
class ParticleBurst extends StatefulWidget {
  final FxStyle style;
  final double area;
  final VoidCallback? onDone;

  const ParticleBurst({super.key, required this.style, this.area = 160, this.onDone});

  @override
  State<ParticleBurst> createState() => _ParticleBurstState();
}

class _ParticleBurstState extends State<ParticleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final random = Random();
    _particles = List.generate(26, (_) {
      final angle = random.nextDouble() * 2 * pi;
      final speed = 50 + random.nextDouble() * 130;
      return _Particle(
        Offset(cos(angle) * speed, sin(angle) * speed),
        3 + random.nextDouble() * 5,
        widget.style.colors[random.nextInt(widget.style.colors.length)],
        angle,
      );
    });
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..forward().whenComplete(() => widget.onDone?.call());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.area),
          painter: _BurstPainter(_particles, _controller.value, widget.style),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final List<_Particle> particles;
  final double t;
  final FxStyle style;

  _BurstPainter(this.particles, this.t, this.style);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final opacity = (1 - t).clamp(0.0, 1.0);
    for (final p in particles) {
      final pos = center +
          p.velocity * t +
          Offset(0, 0.5 * style.gravity * t * t);
      final paint = Paint()..color = p.color.withOpacity(opacity);
      if (style.sparks) {
        paint
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        final dir = Offset(cos(p.angle), sin(p.angle)) * (6 + p.size);
        canvas.drawLine(pos - dir, pos + dir, paint);
      } else {
        canvas.drawCircle(pos, p.size * (1 - t * 0.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => oldDelegate.t != t;
}

/// Număr de damage care plutește în sus și dispare.
class FloatingDamage extends StatefulWidget {
  final String text;
  final Color color;
  final VoidCallback? onDone;

  const FloatingDamage({super.key, required this.text, required this.color, this.onDone});

  @override
  State<FloatingDamage> createState() => _FloatingDamageState();
}

class _FloatingDamageState extends State<FloatingDamage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..forward().whenComplete(() => widget.onDone?.call());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final rise = Curves.easeOutCubic.transform(t);
          final scale = 0.7 + 0.5 * Curves.elasticOut.transform((t * 2).clamp(0.0, 1.0));
          return Transform.translate(
            offset: Offset(0, -46 * rise),
            child: Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: (1 - t * 1.2).clamp(0.0, 1.0),
                child: Text(
                  widget.text,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: widget.color,
                    shadows: const [
                      Shadow(color: Colors.black87, blurRadius: 4, offset: Offset(1, 2)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Poké Bilă desenată vectorial — folosită în animația de aruncare.
class PokeballWidget extends StatelessWidget {
  final double size;

  const PokeballWidget({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _PokeballPainter());
  }
}

class _PokeballPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(rect, pi, pi, true, Paint()..color = const Color(0xFFE3350D));
    canvas.drawArc(rect, 0, pi, true, Paint()..color = const Color(0xFFF4F4F4));
    canvas.drawRect(
      Rect.fromCenter(center: center, width: size.width, height: radius * 0.22),
      Paint()..color = const Color(0xFF1B2432),
    );
    canvas.drawCircle(center, radius * 0.28, Paint()..color = const Color(0xFF1B2432));
    canvas.drawCircle(center, radius * 0.16, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF1B2432),
    );
  }

  @override
  bool shouldRepaint(_PokeballPainter oldDelegate) => false;
}
