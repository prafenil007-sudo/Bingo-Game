import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

class HowToPlayPage extends StatelessWidget {
  const HowToPlayPage({
    super.key,
  });

  Widget rule(
    String number,
    String text,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 18,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor:
                purpleColor,
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(
            width: 15,
          ),

          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          backgroundColor,

      appBar: AppBar(
        backgroundColor:
            backgroundColor,
        centerTitle: true,
        title: const Text(
          'HOW TO PLAY',
          style: TextStyle(
            color: purpleColor,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(
          25,
        ),
        child: Column(
          children: [
            const Icon(
              Icons.grid_view_rounded,
              color: purpleColor,
              size: 75,
            ),

            const SizedBox(
              height: 30,
            ),

            rule(
              '1',
              'Choose a 5 × 5, 6 × 6 or 7 × 7 Bingo board.',
            ),

            rule(
              '2',
              'Create a room or join a multiplayer room.',
            ),

            rule(
              '3',
              'Each player receives a randomly shuffled board.',
            ),

            rule(
              '4',
              'In multiplayer, players take turns choosing one number.',
            ),

            rule(
              '5',
              'When a number is called, that number is marked on both players\' boards.',
            ),

            rule(
              '6',
              'A completed row, column or diagonal counts as one line.',
            ),

            rule(
              '7',
              'The first player to complete 5 lines wins the game.',
            ),
          ],
        ),
      ),
    );
  }
}