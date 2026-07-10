import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import 'widgets.dart';

class _ShopItem {
  final String name;
  final String description;
  final String emoji;
  final int price;
  final int balls;
  final int berries;

  const _ShopItem({
    required this.name,
    required this.description,
    required this.emoji,
    required this.price,
    this.balls = 0,
    this.berries = 0,
  });
}

const _items = [
  _ShopItem(
    name: '5 Poké Bile',
    description: 'Muniție de bază pentru capturi',
    emoji: '⚪',
    price: 50,
    balls: 5,
  ),
  _ShopItem(
    name: '10 Boabe',
    description: 'XP și prietenie pentru creaturi',
    emoji: '🍓',
    price: 40,
    berries: 10,
  ),
  _ShopItem(
    name: 'Pachet Antrenor',
    description: '10 bile + 15 boabe — cel mai bun raport',
    emoji: '🎒',
    price: 110,
    balls: 10,
    berries: 15,
  ),
  _ShopItem(
    name: 'Pachet Maestru',
    description: '25 bile + 30 boabe pentru sesiuni lungi',
    emoji: '💼',
    price: 250,
    balls: 25,
    berries: 30,
  ),
];

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();

    return Scaffold(
      appBar: AppBar(title: const Text('Shop')),
      body: Column(
        children: [
          // Soldul
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: panelNavy,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: gold.withOpacity(0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('🪙 ${store.profile.coins}',
                    style: GoogleFonts.nunito(
                        fontSize: 20, fontWeight: FontWeight.w800, color: gold)),
                Text('⚪ ${store.profile.pokeballs}',
                    style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700)),
                Text('🍓 ${store.profile.berries}',
                    style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Câștigi monede din capturi (+10), waypoints (+5) și victorii în Arenă (+25).',
              style: TextStyle(fontSize: 12, color: Colors.white54),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = _items[index];
                final affordable = store.profile.coins >= item.price;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: deepNavy,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child:
                              Text(item.emoji, style: const TextStyle(fontSize: 26)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name,
                                  style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w800, fontSize: 15)),
                              Text(item.description,
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.white54)),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: !affordable
                              ? null
                              : () async {
                                  final ok = await context.read<PlayerStore>().buy(
                                        price: item.price,
                                        balls: item.balls,
                                        berries: item.berries,
                                      );
                                  if (ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content:
                                              Text('${item.emoji} ${item.name} — cumpărat!')),
                                    );
                                  }
                                },
                          child: Text('🪙 ${item.price}'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
