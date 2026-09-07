import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_settings.dart';

class GenderOption extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const GenderOption({
    super.key,
    required this.text,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        playTouchSound();
        onTap();
      },
      borderRadius:
          BorderRadius.circular(16),

      child: AnimatedContainer(
        duration: const Duration(
          milliseconds: 200,
        ),

        height: 72,

        decoration: BoxDecoration(
          color: selected
              ? purpleColor.withValues(
                  alpha: 0.15,
                )
              : cardColor,

          borderRadius:
              BorderRadius.circular(16),

          border: Border.all(
            color: selected
                ? purpleColor
                : const Color(
                    0xFF343746,
                  ),
            width:
                selected ? 2 : 1,
          ),
        ),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected
                  ? purpleColor
                  : Colors.grey,
              size: 25,
            ),

            const SizedBox(
              height: 5,
            ),

            Text(
              text,
              style: TextStyle(
                color: selected
                    ? purpleColor
                    : Colors.grey,
                fontSize: 13,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}