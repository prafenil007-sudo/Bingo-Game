import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/app_colors.dart';
import '../../core/app_settings.dart';
import '../../services/player_profile.dart';

import 'edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() =>
      _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
 String name = 'Player';
  int age = 0;
  String gender = '';

  int gamesPlayed = 0;
  int wins = 0;
  int losses = 0;

  bool loading = true;

  StreamSubscription<DatabaseEvent>?
    statsSubscription;

  @override
  void initState() {
    super.initState();

    loadProfile();
    listenToStats();
  }

  void listenToStats() {
  final user =
      FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  final statsRef =
      FirebaseDatabase.instance.ref(
    'users/${user.uid}/stats',
  );

  statsSubscription =
      statsRef.onValue.listen(
    (event) {
      if (!mounted) {
        return;
      }

      final value =
          event.snapshot.value;

      if (value is! Map) {
        setState(() {
          gamesPlayed = 0;
          wins = 0;
          losses = 0;
        });

        return;
      }

      setState(() {
        gamesPlayed =
            (value['gamesPlayed']
                        as num?)
                    ?.toInt() ??
                0;

        wins =
            (value['wins'] as num?)
                    ?.toInt() ??
                0;

        losses =
            (value['losses'] as num?)
                    ?.toInt() ??
                0;
      });
    },
  );
}

  Future<void> loadProfile() async {
    // Local profile data
    final savedName =
        await PlayerProfile.getName();

    final savedAge =
        await PlayerProfile.getAge();

    final savedGender =
        await PlayerProfile.getGender();

    int firebaseGames = 0;
    int firebaseWins = 0;
    int firebaseLosses = 0;

    try {
      final user =
          FirebaseAuth.instance.currentUser;

      if (user != null) {
        final snapshot =
            await FirebaseDatabase.instance
                .ref('users/${user.uid}')
                .get();

        if (snapshot.exists) {
          final data =
              Map<String, dynamic>.from(
            snapshot.value as Map,
          );

          final rawStats = data['stats'];

          if (rawStats is Map) {
            firebaseGames =
                (rawStats['gamesPlayed']
                            as num?)
                        ?.toInt() ??
                    0;

            firebaseWins =
                (rawStats['wins'] as num?)
                        ?.toInt() ??
                    0;

            firebaseLosses =
                (rawStats['losses'] as num?)
                        ?.toInt() ??
                    0;
          }
        }
      }
    } catch (e) {
      debugPrint(
        'PROFILE FIREBASE LOAD ERROR: $e',
      );
    }

    if (!mounted) return;

    setState(() {
      name = savedName;
      age = savedAge;
      gender = savedGender;

      gamesPlayed = firebaseGames;
      wins = firebaseWins;
      losses = firebaseLosses;

      loading = false;
    });
  }

  Future<void> openEditProfile() async {
    final changed =
        await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilePage(
          currentName: name,
          currentAge: age,
        ),
      ),
    );

    if (changed == true && mounted) {
      await loadProfile();
    }
  }

    Widget buildStatCard({
    required String title,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius:
              BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: purpleColor,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: backgroundColor,
        centerTitle: true,
        title: const Text(
          'PROFILE',
          style: TextStyle(
            color: purpleColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

        body: loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: purpleColor,
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(25),
                child: Column(
                children: [
                  const SizedBox(height: 30),

                  const CircleAvatar(
                    radius: 55,
                    backgroundColor:
                        purpleColor,
                    child: Icon(
                      Icons.person_rounded,
                      size: 65,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 25),

                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Age: $age',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                  
                  const SizedBox(height: 8),

                  Text(
                    'Gender: $gender',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 40),


                    Row(
                  children: [
                    buildStatCard(
                      title: 'Games',
                      value: '$gamesPlayed',
                    ),

                    const SizedBox(width: 10),

                    buildStatCard(
                      title: 'Wins',
                      value: '$wins',
                    ),

                    const SizedBox(width: 10),

                    buildStatCard(
                      title: 'Losses',
                      value: '$losses',
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius:
                        BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Win Rate',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 15,
                        ),
                      ),

                      Text(
                        gamesPlayed == 0
                            ? '0%'
                            : '${((wins / gamesPlayed) * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: purpleColor,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        playTouchSound();
                        openEditProfile();
                      },
                      icon: const Icon(
                        Icons.edit_outlined,
                      ),
                      label: const Text(
                        'EDIT PROFILE',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            purpleColor,
                        foregroundColor:
                            Colors.white,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
