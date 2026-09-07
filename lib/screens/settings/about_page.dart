import 'package:flutter/material.dart';

import '../../core/app_colors.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({
    super.key,
  });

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
          'ABOUT',
          style: TextStyle(
            color: purpleColor,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: Center(
        child: Padding(
          padding:
              const EdgeInsets.all(
            30,
          ),
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration:
                    BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius.circular(
                    28,
                  ),
                  border:
                      Border.all(
                    color:
                        purpleColor,
                  ),
                ),
                child:
                    const Icon(
                  Icons.grid_view_rounded,
                  size: 65,
                  color:
                      purpleColor,
                ),
              ),

              const SizedBox(
                height: 25,
              ),

              const Text(
                'BINGO',
                style: TextStyle(
                  color:
                      Colors.white,
                  fontSize: 32,
                  fontWeight:
                      FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              const Text(
                'Version 1.0.0',
                style: TextStyle(
                  color:
                      Colors.grey,
                ),
              ),

              const SizedBox(
                height: 30,
              ),

              const Text(
                'A multiplayer Bingo game built with Flutter and Firebase.',
                textAlign:
                    TextAlign.center,
                style: TextStyle(
                  color:
                      Colors.white70,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),

              const SizedBox(
                height: 25,
              ),

              const Text(
                'Play • Connect • Bingo',
                style: TextStyle(
                  color:
                      purpleColor,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}