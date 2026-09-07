import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../widgets/game_card.dart';

import '../game/game_mode_page.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  void openMode(
    BuildContext context,
    int size,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            GameModePage(size: size),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,


      body: SafeArea(
        child: Column(
          children: [
            // -------------------------
            // HEADER
            // -------------------------

            Container(
              height: 95,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: Row(
                children: [

                  const SizedBox(
                      width: 48,
                    ),

                  const Spacer(),

                  const Text(
                    'BINGO',
                    style: TextStyle(
                      color: Color(0xFFD7B3FF),
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                    ),
                  ),

                  const Spacer(),

                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.emoji_events_outlined,
                      color: purpleColor,
                      size: 32,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              height: 1,
              margin:
                  const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              color: purpleColor,
            ),

            const SizedBox(height: 25),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: ListView(
                  padding: const EdgeInsets.only(
                    top: 10,
                    bottom: 30,
                  ),
                  children: [
                        GameCard(
                          size: 5,
                          title: 'CLASSIC',
                          subtitle: 'Numbers 1 - 25',
                          color: purpleColor,
                          onTap: () {
                            openMode(
                              context,
                              5,
                            );
                          },
                        ),

                        const SizedBox(height: 20),

                        GameCard(
                          size: 6,
                          title: 'ADVANCED',
                          subtitle: 'Numbers 1 - 36',
                          color: blueColor,
                          onTap: () {
                            openMode(
                              context,
                              6,
                            );
                          },
                        ),

                        const SizedBox(height: 20),

                        GameCard(
                          size: 7,
                          title: 'EXPERT',
                          subtitle: 'Numbers 1 - 49',
                          color: orangeColor,
                          onTap: () {
                            openMode(
                              context,
                              7,
                            );
                          },
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
