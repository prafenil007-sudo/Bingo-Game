import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_settings.dart';

import 'about_page.dart';
import 'how_to_play_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
  });

  @override
  State<SettingsPage> createState() =>
      _SettingsPageState();
}

class _SettingsPageState
    extends State<SettingsPage> {
  late bool soundEnabled;
  late bool vibrationEnabled;

  @override
  void initState() {
    super.initState();

    soundEnabled =
        AppSettings.soundEnabled;

    vibrationEnabled =
        AppSettings.vibrationEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          backgroundColor,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor:
            backgroundColor,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'SETTINGS',
          style: TextStyle(
            color: purpleColor,
            fontSize: 25,
            fontWeight:
                FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),

      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.fromLTRB(
            22,
            30,
            22,
            35,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // ===============================================
              // PREFERENCES TITLE
              // ===============================================

              const Text(
                'PREFERENCES',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  fontWeight:
                      FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // ===============================================
              // SOUND + VIBRATION CARD
              // ===============================================

              Container(
                decoration:
                    BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius.circular(
                    22,
                  ),
                  border: Border.all(
                    color: const Color(
                      0xFF222532,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    // SOUND
                    SwitchListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      secondary: const Icon(
                        Icons
                            .volume_up_outlined,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'Sound Effects',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      subtitle: const Padding(
                        padding:
                            EdgeInsets.only(
                          top: 4,
                        ),
                        child: Text(
                          'Button and game sounds',
                          style: TextStyle(
                            color:
                                Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      value:
                          soundEnabled,

                      activeThumbColor:
                          purpleColor,

                      onChanged:
                          (value) async {
                        setState(() {
                          soundEnabled =
                              value;
                        });

                        await AppSettings
                            .setSound(
                          value,
                        );
                      },
                    ),

                    const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: Color(
                        0xFF292C38,
                      ),
                    ),

                    // VIBRATION
                    SwitchListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      secondary: const Icon(
                        Icons.vibration,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'Vibration',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      subtitle: const Padding(
                        padding:
                            EdgeInsets.only(
                          top: 4,
                        ),
                        child: Text(
                          'Touch haptic feedback',
                          style: TextStyle(
                            color:
                                Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      value:
                          vibrationEnabled,

                      activeThumbColor:
                          purpleColor,

                      onChanged:
                          (value) async {
                        setState(() {
                          vibrationEnabled =
                              value;
                        });

                        await AppSettings
                            .setVibration(
                          value,
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 35,
              ),

              // ===============================================
              // MORE TITLE
              // ===============================================

              const Text(
                'MORE',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  fontWeight:
                      FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // ===============================================
              // HOW TO PLAY + ABOUT CARD
              // ===============================================

              Container(
                decoration:
                    BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius.circular(
                    22,
                  ),
                  border: Border.all(
                    color: const Color(
                      0xFF222532,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    // HOW TO PLAY
                    ListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      leading: const Icon(
                        Icons
                            .menu_book_rounded,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'How to Play',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      trailing: const Icon(
                        Icons
                            .arrow_forward_ios_rounded,
                        color:
                            Colors.grey,
                        size: 17,
                      ),

                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const HowToPlayPage(),
                          ),
                        );
                      },
                    ),

                    const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: Color(
                        0xFF292C38,
                      ),
                    ),

                    // ABOUT
                    ListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      leading: const Icon(
                        Icons.info_outline,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'About',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      trailing: const Icon(
                        Icons
                            .arrow_forward_ios_rounded,
                        color:
                            Colors.grey,
                        size: 17,
                      ),

                      onTap: () {
                        playTouchSound();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const AboutPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}