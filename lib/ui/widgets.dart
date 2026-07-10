import 'package:flutter/material.dart';

import '../data/models.dart';

const deepNavy = Color(0xFF1B2432);
const panelNavy = Color(0xFF242F44);
const pokeRed = Color(0xFFE3350D);
const gold = Color(0xFFFFCB05);

Color typeColor(CreatureType type) {
  switch (type) {
    case CreatureType.normal:
      return const Color(0xFFA8A878);
    case CreatureType.fire:
      return const Color(0xFFF08030);
    case CreatureType.water:
      return const Color(0xFF6890F0);
    case CreatureType.grass:
      return const Color(0xFF78C850);
    case CreatureType.electric:
      return const Color(0xFFF8D030);
    case CreatureType.bug:
      return const Color(0xFFA8B820);
    case CreatureType.poison:
      return const Color(0xFFA040A0);
    case CreatureType.flying:
      return const Color(0xFFA890F0);
    case CreatureType.ground:
      return const Color(0xFFE0C068);
    case CreatureType.rock:
      return const Color(0xFFB8A038);
    case CreatureType.ghost:
      return const Color(0xFF705898);
    case CreatureType.psychic:
      return const Color(0xFFF85888);
    case CreatureType.ice:
      return const Color(0xFF98D8D8);
    case CreatureType.fighting:
      return const Color(0xFFC03028);
    case CreatureType.dragon:
      return const Color(0xFF7038F8);
  }
}

class TypeChip extends StatelessWidget {
  final CreatureType type;

  const TypeChip(this.type, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: typeColor(type),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        type.label,
        style: const TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }
}

class HpBar extends StatelessWidget {
  final double fraction;

  const HpBar({super.key, required this.fraction});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: fraction.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final color = value > 0.5
            ? const Color(0xFF4CAF50)
            : value > 0.2
                ? const Color(0xFFFFC107)
                : const Color(0xFFF44336);
        return ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 10,
            backgroundColor: const Color(0xFF37415A),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        );
      },
    );
  }
}
