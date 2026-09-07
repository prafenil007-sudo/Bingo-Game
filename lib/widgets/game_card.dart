import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_settings.dart';

class GameCard extends StatelessWidget {
  final int size;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const GameCard({
    super.key,
    required this.size,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius:
          BorderRadius.circular(22),

      onTap: () {
        playTouchSound();
        onTap();
      },

      child: Container(
        width: double.infinity,
        height: 125,

        padding:
            const EdgeInsets.symmetric(
          horizontal: 22,
        ),

        decoration: BoxDecoration(
          color: cardColor,

          borderRadius:
              BorderRadius.circular(22),

          border: Border.all(
            color: color,
            width: 1.4,
          ),

          boxShadow: [
            BoxShadow(
              color: color.withValues(
                alpha: 0.08,
              ),
              blurRadius: 16,
              spreadRadius: 1,
            ),
          ],
        ),

        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,

              decoration: BoxDecoration(
                color: color.withValues(
                  alpha: 0.10,
                ),

                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
              ),

              child: Icon(
                Icons.grid_view_rounded,
                size: 36,
                color: color,
              ),
            ),

            const SizedBox(
              width: 22,
            ),

            Expanded(
              child: Column(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    '$size × $size',
                    style:
                        const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 5,
                  ),

                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight:
                          FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(
                    height: 5,
                  ),

                  Text(
                    subtitle,
                    style:
                        const TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            Icon(
              Icons.arrow_forward_ios_rounded,
              color: color,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}