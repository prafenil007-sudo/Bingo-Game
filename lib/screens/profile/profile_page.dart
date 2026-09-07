import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../services/player_profile.dart';

import 'edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
  });

  @override
  State<ProfilePage> createState() =>
      _ProfilePageState();
}

class _ProfilePageState
    extends State<ProfilePage> {
  String name = 'Player';
  int age = 0;
  String gender = '';

  int gamesPlayed = 0;
  int wins = 0;
  int losses = 0;

  bool loading = true;

  StreamSubscription<User?>?
      authSubscription;

  StreamSubscription<DatabaseEvent>?
      statsSubscription;

  // ============================================================
  // INITIALIZE
  // ============================================================

  @override
  void initState() {
    super.initState();

    loadProfile();
    listenToFirebaseStats();
  }

  // ============================================================
  // CLEAN UP
  // ============================================================

  @override
  void dispose() {
    authSubscription?.cancel();
    statsSubscription?.cancel();

    super.dispose();
  }

  // ============================================================
  // FIRST LETTER
  // ============================================================

  String get profileInitial {
    final cleanName = name.trim();

    if (cleanName.isEmpty) {
      return '?';
    }

    return cleanName[0].toUpperCase();
  }

  // ============================================================
  // WIN RATE
  // ============================================================

  double get winRate {
    if (gamesPlayed == 0) {
      return 0;
    }

    return wins / gamesPlayed;
  }

  String get winRateText {
    if (gamesPlayed == 0) {
      return '0%';
    }

    return '${(winRate * 100).toStringAsFixed(0)}%';
  }

  // ============================================================
  // LOAD LOCAL PROFILE
  // ============================================================

  Future<void> loadProfile() async {
    try {
      final savedName =
          await PlayerProfile.getName();

      final savedAge =
          await PlayerProfile.getAge();

      final savedGender =
          await PlayerProfile.getGender();

      if (!mounted) {
        return;
      }

      setState(() {
        name = savedName;
        age = savedAge;
        gender = savedGender;

        loading = false;
      });
    } catch (e) {
      debugPrint(
        'PROFILE LOAD ERROR: $e',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        loading = false;
      });
    }
  }

  // ============================================================
  // LIVE FIREBASE STATS
  // ============================================================

  void listenToFirebaseStats() {
    authSubscription =
        FirebaseAuth.instance
            .authStateChanges()
            .listen(
      (user) {
        statsSubscription?.cancel();
        statsSubscription = null;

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
                  (value['wins']
                              as num?)
                          ?.toInt() ??
                      0;

              losses =
                  (value['losses']
                              as num?)
                          ?.toInt() ??
                      0;
            });
          },
          onError: (error) {
            debugPrint(
              'PROFILE STATS ERROR: '
              '$error',
            );
          },
        );
      },
    );
  }

  // ============================================================
  // EDIT PROFILE
  // ============================================================

  Future<void> openEditProfile() async {
    final changed =
        await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditProfilePage(
          currentName: name,
          currentAge: age,
        ),
      ),
    );

    if (changed == true &&
        mounted) {
      await loadProfile();
    }
  }

  // ============================================================
  // STAT CARD
  // ============================================================

  Widget buildStatCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          vertical: 18,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius:
              BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white
                .withValues(
              alpha: 0.06,
            ),
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: purpleColor,
              size: 23,
            ),

            const SizedBox(
              height: 9,
            ),

            Text(
              value,
              style:
                  const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 5,
            ),

            Text(
              title,
              textAlign:
                  TextAlign.center,
              style:
                  const TextStyle(
                color: Colors.grey,
                fontSize: 12,
                fontWeight:
                    FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          backgroundColor,

      appBar: AppBar(
        automaticallyImplyLeading:
            false,
        backgroundColor:
            backgroundColor,
        elevation: 0,
        centerTitle: true,

        title: const Text(
          'PROFILE',
          style: TextStyle(
            color: purpleColor,
            fontSize: 22,
            fontWeight:
                FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),

      body: loading
          ? const Center(
              child:
                  CircularProgressIndicator(
                color: purpleColor,
              ),
            )
          : SafeArea(
              top: false,
              child:
                  SingleChildScrollView(
                physics:
                    const BouncingScrollPhysics(),
                padding:
                    const EdgeInsets.fromLTRB(
                  22,
                  15,
                  22,
                  35,
                ),
                child: Column(
                  children: [
                    // ==========================================
                    // PROFILE HEADER
                    // ==========================================

                    Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets
                              .fromLTRB(
                        20,
                        28,
                        20,
                        26,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            cardColor,
                        borderRadius:
                            BorderRadius
                                .circular(
                          25,
                        ),
                        border:
                            Border.all(
                          color:
                              purpleColor
                                  .withValues(
                            alpha:
                                0.18,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          // ------------------------------
                          // INITIAL AVATAR
                          // ------------------------------

                          Container(
                            width: 112,
                            height: 112,
                            decoration:
                                BoxDecoration(
                              shape:
                                  BoxShape
                                      .circle,
                              gradient:
                                  LinearGradient(
                                begin:
                                    Alignment
                                        .topLeft,
                                end:
                                    Alignment
                                        .bottomRight,
                                colors: [
                                  purpleColor,
                                  purpleColor
                                      .withValues(
                                    alpha:
                                        0.70,
                                  ),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      purpleColor
                                          .withValues(
                                    alpha:
                                        0.30,
                                  ),
                                  blurRadius:
                                      24,
                                  spreadRadius:
                                      2,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                profileInitial,
                                style:
                                    const TextStyle(
                                  color:
                                      Colors
                                          .white,
                                  fontSize:
                                      46,
                                  fontWeight:
                                      FontWeight
                                          .w900,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(
                            height: 22,
                          ),

                          // ------------------------------
                          // NAME
                          // ------------------------------

                          Text(
                            name,
                            textAlign:
                                TextAlign
                                    .center,
                            style:
                                const TextStyle(
                              color:
                                  Colors
                                      .white,
                              fontSize:
                                  27,
                              fontWeight:
                                  FontWeight
                                      .bold,
                            ),
                          ),

                          const SizedBox(
                            height: 14,
                          ),

                          // ------------------------------
                          // AGE + GENDER
                          // ------------------------------

                          Wrap(
                            alignment:
                                WrapAlignment
                                    .center,
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              buildInfoChip(
                                icon:
                                    Icons
                                        .cake_outlined,
                                text:
                                    'Age $age',
                              ),
                              buildInfoChip(
                                icon:
                                    Icons
                                        .person_outline_rounded,
                                text:
                                    gender
                                            .isEmpty
                                        ? 'Gender'
                                        : gender,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    // ==========================================
                    // STATS TITLE
                    // ==========================================

                    const Align(
                      alignment:
                          Alignment
                              .centerLeft,
                      child: Text(
                        'MATCH STATS',
                        style:
                            TextStyle(
                          color:
                              Colors
                                  .grey,
                          fontSize:
                              12,
                          fontWeight:
                              FontWeight
                                  .bold,
                          letterSpacing:
                              1.8,
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 12,
                    ),

                    // ==========================================
                    // GAMES / WINS / LOSSES
                    // ==========================================

                    Row(
                      children: [
                        buildStatCard(
                          icon:
                              Icons
                                  .sports_esports_rounded,
                          title:
                              'Games',
                          value:
                              '$gamesPlayed',
                        ),

                        const SizedBox(
                          width: 10,
                        ),

                        buildStatCard(
                          icon:
                              Icons
                                  .emoji_events_rounded,
                          title:
                              'Wins',
                          value:
                              '$wins',
                        ),

                        const SizedBox(
                          width: 10,
                        ),

                        buildStatCard(
                          icon:
                              Icons
                                  .close_rounded,
                          title:
                              'Losses',
                          value:
                              '$losses',
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==========================================
                    // WIN RATE
                    // ==========================================

                    Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets
                              .all(
                        18,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            cardColor,
                        borderRadius:
                            BorderRadius
                                .circular(
                          18,
                        ),
                        border:
                            Border.all(
                          color:
                              Colors
                                  .white
                                  .withValues(
                            alpha:
                                0.06,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width:
                                    42,
                                height:
                                    42,
                                decoration:
                                    BoxDecoration(
                                  color:
                                      purpleColor
                                          .withValues(
                                    alpha:
                                        0.12,
                                  ),
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    12,
                                  ),
                                ),
                                child:
                                    const Icon(
                                  Icons
                                      .trending_up_rounded,
                                  color:
                                      purpleColor,
                                ),
                              ),

                              const SizedBox(
                                width:
                                    13,
                              ),

                              const Expanded(
                                child:
                                    Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    Text(
                                      'Win Rate',
                                      style:
                                          TextStyle(
                                        color:
                                            Colors.white,
                                        fontSize:
                                            16,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(
                                      height:
                                          2,
                                    ),
                                    Text(
                                      'Your overall match performance',
                                      style:
                                          TextStyle(
                                        color:
                                            Colors.grey,
                                        fontSize:
                                            12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              Text(
                                winRateText,
                                style:
                                    const TextStyle(
                                  color:
                                      purpleColor,
                                  fontSize:
                                      23,
                                  fontWeight:
                                      FontWeight
                                          .w900,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(
                            height: 17,
                          ),

                          ClipRRect(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                            child:
                                LinearProgressIndicator(
                              value:
                                  winRate
                                      .clamp(
                                0.0,
                                1.0,
                              ),
                              minHeight:
                                  8,
                              backgroundColor:
                                  Colors
                                      .white
                                      .withValues(
                                alpha:
                                    0.08,
                              ),
                              color:
                                  purpleColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    // ==========================================
                    // EDIT PROFILE BUTTON
                    // ==========================================

                    SizedBox(
                      width:
                          double.infinity,
                      height: 56,
                      child:
                          ElevatedButton
                              .icon(
                        onPressed:
                            openEditProfile,
                        icon:
                            const Icon(
                          Icons
                              .edit_rounded,
                        ),
                        label:
                            const Text(
                          'EDIT PROFILE',
                          style:
                              TextStyle(
                            fontSize:
                                15,
                            fontWeight:
                                FontWeight
                                    .bold,
                            letterSpacing:
                                0.5,
                          ),
                        ),
                        style:
                            ElevatedButton
                                .styleFrom(
                          backgroundColor:
                              purpleColor,
                          foregroundColor:
                              Colors
                                  .white,
                          elevation: 0,
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              16,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // ============================================================
  // INFO CHIP
  // ============================================================

  Widget buildInfoChip({
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color:
            Colors.white.withValues(
          alpha: 0.05,
        ),
        borderRadius:
            BorderRadius.circular(30),
        border: Border.all(
          color:
              Colors.white.withValues(
            alpha: 0.07,
          ),
        ),
      ),
      child: Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 17,
            color: purpleColor,
          ),
          const SizedBox(
            width: 6,
          ),
          Text(
            text,
            style:
                const TextStyle(
              color:
                  Colors.white70,
              fontSize: 13,
              fontWeight:
                  FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}