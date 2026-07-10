import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/cloud.dart';
import '../data/player_store.dart';
import 'widgets.dart';

/// Profilul antrenorului: nume, statistici și contul de cloud.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _working = false;

  Future<void> _signIn(Future<User?> Function() method) async {
    setState(() => _working = true);
    try {
      final user = await method();
      if (user != null && mounted) {
        final message = await context.read<PlayerStore>().reconcileWithCloud();
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('✅ $message')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Autentificare eșuată: verifică setările Firebase. ($e)')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final profile = store.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Profilul meu')),
      body: StreamBuilder<User?>(
        stream: Cloud.instance.authChanges,
        builder: (context, snapshot) {
          final user = snapshot.data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Cartea de antrenor
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: const BoxDecoration(
                              color: gold,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${store.trainerLevel}',
                              style: GoogleFonts.nunito(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: deepNavy),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(profile.trainerName,
                                    style: GoogleFonts.nunito(
                                        fontSize: 19, fontWeight: FontWeight.w800)),
                                Text('Nivel de antrenor ${store.trainerLevel}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.white54)),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _editName(context, profile.trainerName),
                            icon: const Icon(Icons.edit, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      HpBar(fraction: store.trainerProgress),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _stat('Creaturi', '${store.creatures.length}'),
                          _stat('Capturi', '${store.missionValue('catches')}'),
                          _stat('Campanie', '${store.campaignCleared}/30'),
                          _stat('Rank', store.rankName),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Contul de cloud
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cont & salvare în cloud',
                          style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 8),
                      if (!Cloud.instance.ready)
                        const Text(
                          'Cloud-ul nu e disponibil momentan — progresul se salvează local.',
                          style: TextStyle(fontSize: 12, color: Colors.white54),
                        )
                      else if (user == null) ...[
                        const Text(
                          'Conectează-te ca progresul tău să fie salvat în cloud și să intri în leaderboard-ul global + PVP.',
                          style: TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _working
                                ? null
                                : () => _signIn(Cloud.instance.signInWithGoogle),
                            icon: const Icon(Icons.login, size: 18),
                            label: const Text('Conectare cu Google'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _working
                                ? null
                                : () => _signIn(Cloud.instance.signInAsGuest),
                            child: const Text('Continuă ca oaspete'),
                          ),
                        ),
                      ] else ...[
                        Row(
                          children: [
                            const Icon(Icons.cloud_done,
                                color: Color(0xFF4CAF50), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                user.isAnonymous
                                    ? 'Conectat ca oaspete'
                                    : 'Conectat: ${user.email ?? user.displayName ?? 'cont Google'}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Progresul se sincronizează automat.',
                          style: TextStyle(fontSize: 11, color: Colors.white54),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _working
                                ? null
                                : () async {
                                    await Cloud.instance.pushNow();
                                    await Cloud.instance.signOut();
                                  },
                            child: const Text('Deconectare'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(value,
            style: GoogleFonts.nunito(
                fontSize: 16, fontWeight: FontWeight.w800, color: gold)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.white54)),
      ],
    );
  }

  void _editName(BuildContext context, String current) {
    final controller = TextEditingController(text: current);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panelNavy,
        title: const Text('Numele de antrenor'),
        content: TextField(
          controller: controller,
          maxLength: 20,
          decoration: const InputDecoration(hintText: 'Ex: Andrei'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Anulează'),
          ),
          FilledButton(
            onPressed: () {
              context.read<PlayerStore>().setTrainerName(controller.text);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Salvează'),
          ),
        ],
      ),
    );
  }
}
