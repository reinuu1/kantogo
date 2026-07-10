import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// O intrare din leaderboard-ul global — și, totodată, un adversar de PVP:
/// echipa publicată a unui jucător real.
class LeaderEntry {
  final String uid;
  final String name;
  final int rating;
  final int wins;
  final int trainerLevel;
  final int? creatureSpeciesId;
  final int creatureLevel;

  const LeaderEntry({
    required this.uid,
    required this.name,
    required this.rating,
    required this.wins,
    required this.trainerLevel,
    this.creatureSpeciesId,
    this.creatureLevel = 5,
  });

  factory LeaderEntry.fromDoc(String uid, Map<String, dynamic> data) =>
      LeaderEntry(
        uid: uid,
        name: data['name'] as String? ?? 'Antrenor',
        rating: data['rating'] as int? ?? 0,
        wins: data['wins'] as int? ?? 0,
        trainerLevel: data['trainerLevel'] as int? ?? 1,
        creatureSpeciesId: data['creatureSpeciesId'] as int?,
        creatureLevel: data['creatureLevel'] as int? ?? 5,
      );
}

/// Serviciul de cloud: autentificare, sincronizarea progresului și
/// leaderboard-ul global. Totul e defensiv — dacă Firebase nu e disponibil,
/// jocul merge mai departe local, fără erori vizibile.
class Cloud {
  Cloud._();
  static final Cloud instance = Cloud._();

  bool ready = false;
  Timer? _pushDebounce;
  Map<String, dynamic> Function()? _snapshotProvider;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      ready = true;
    } catch (e) {
      debugPrint('Firebase indisponibil: $e');
      ready = false;
    }
  }

  User? get user => ready ? FirebaseAuth.instance.currentUser : null;
  bool get signedIn => user != null;

  Stream<User?> get authChanges =>
      ready ? FirebaseAuth.instance.authStateChanges() : const Stream.empty();

  Future<User?> signInWithGoogle() async {
    if (!ready) return null;
    final credential =
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
    return credential.user;
  }

  Future<User?> signInAsGuest() async {
    if (!ready) return null;
    final credential = await FirebaseAuth.instance.signInAnonymously();
    return credential.user;
  }

  Future<void> signOut() async {
    if (!ready) return;
    await FirebaseAuth.instance.signOut();
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _leaderDoc(String uid) =>
      FirebaseFirestore.instance.collection('leaderboard').doc(uid);

  /// Înregistrează sursa de date pentru push-urile automate.
  void bindSnapshotProvider(Map<String, dynamic> Function() provider) {
    _snapshotProvider = provider;
  }

  /// Programează un push în cloud (debounce 4s — nu la fiecare tap).
  void schedulePush() {
    if (!ready || user == null || _snapshotProvider == null) return;
    _pushDebounce?.cancel();
    _pushDebounce = Timer(const Duration(seconds: 4), pushNow);
  }

  Future<void> pushNow() async {
    final currentUser = user;
    final provider = _snapshotProvider;
    if (!ready || currentUser == null || provider == null) return;
    try {
      final data = provider();
      await _userDoc(currentUser.uid).set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Cartea de vizită publică: rating + echipa de PVP
      final leader = data['leaderboard'] as Map<String, dynamic>?;
      if (leader != null) {
        await _leaderDoc(currentUser.uid).set({
          ...leader,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Cloud push eșuat: $e');
    }
  }

  Future<Map<String, dynamic>?> pull() async {
    final currentUser = user;
    if (!ready || currentUser == null) return null;
    try {
      final snapshot = await _userDoc(currentUser.uid).get();
      return snapshot.data();
    } catch (e) {
      debugPrint('Cloud pull eșuat: $e');
      return null;
    }
  }

  Future<List<LeaderEntry>> topPlayers({int limit = 20}) async {
    if (!ready) return [];
    try {
      final query = await FirebaseFirestore.instance
          .collection('leaderboard')
          .orderBy('rating', descending: true)
          .limit(limit)
          .get();
      return [
        for (final doc in query.docs) LeaderEntry.fromDoc(doc.id, doc.data())
      ];
    } catch (e) {
      debugPrint('Leaderboard indisponibil: $e');
      return [];
    }
  }

  /// Un adversar real pentru PVP asincron: ales aleator din top,
  /// excluzându-te pe tine.
  Future<LeaderEntry?> findOpponent() async {
    final entries = await topPlayers(limit: 25);
    final candidates = entries
        .where((e) => e.uid != user?.uid && e.creatureSpeciesId != null)
        .toList();
    if (candidates.isEmpty) return null;
    candidates.shuffle();
    return candidates.first;
  }
}
