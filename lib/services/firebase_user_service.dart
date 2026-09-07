import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

class FirebaseUserService {
  static final DatabaseReference _users =
      FirebaseDatabase.instance.ref('users');

  static Future<void> createOrUpdateUser({
    required String name,
    required String gender,
  }) async {
    try {
      final user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint(
          'USER SAVE SKIPPED: Firebase user not logged in',
        );
        return;
      }

      final userRef =
          _users.child(user.uid);

      final snapshot =
          await userRef.get();

      if (!snapshot.exists) {
        await userRef.set({
          'name': name,
          'gender': gender,
          'createdAt':
              ServerValue.timestamp,
          'updatedAt':
              ServerValue.timestamp,
          'stats': {
            'gamesPlayed': 0,
            'wins': 0,
            'losses': 0,
          },
        });

        debugPrint(
          'FIREBASE USER CREATED ✅',
        );
      } else {
        await userRef.update({
          'name': name,
          'gender': gender,
          'updatedAt':
              ServerValue.timestamp,
        });

        debugPrint(
          'FIREBASE USER UPDATED ✅',
        );
      }
    } catch (e) {
      debugPrint(
        'FIREBASE USER SAVE ERROR: $e',
      );
    }
  }

  static Future<void> recordGameResult({
    required String winnerId,
    required String loserId,
  }) async {
    try {
      final root =
          FirebaseDatabase.instance.ref();

      await root.update({
        'users/$winnerId/stats/gamesPlayed':
            ServerValue.increment(1),

        'users/$winnerId/stats/wins':
            ServerValue.increment(1),

        'users/$loserId/stats/gamesPlayed':
            ServerValue.increment(1),

        'users/$loserId/stats/losses':
            ServerValue.increment(1),
      });

      debugPrint(
        'PLAYER STATS UPDATED ✅',
      );
    } catch (e) {
      debugPrint(
        'PLAYER STATS UPDATE ERROR: $e',
      );
    }
  }
}