import 'package:flutter/material.dart';

import '../core/app_navigator.dart';
import '../core/app_settings.dart';
import '../models/room_session.dart';
import '../services/room_service.dart';

void showLeaveMatchDialog(
  RoomSession session,
) {
  final context =
      appNavigatorKey.currentContext;

  if (context == null) return;

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor:
            const Color(0xFF171925),

        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(24),
        ),

        title: const Text(
          'LEAVE MATCH?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight:
                FontWeight.bold,
          ),
        ),

        content: const Text(
          'If you leave, your opponent wins the match.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.grey,
            fontSize: 15,
          ),
        ),

        actionsAlignment:
            MainAxisAlignment.center,

        actions: [
          SizedBox(
            width: 150,
            height: 48,
            child: ElevatedButton(
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    Colors.redAccent,
                foregroundColor:
                    Colors.white,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
              ),

              onPressed: () async {
                playTouchSound();

                try {
                  await RoomService.leaveMatch(
                    session,
                  );

                  if (!dialogContext.mounted) {
                    return;
                  }

                  Navigator.pop(
                    dialogContext,
                  );

                  Navigator.of(
                    context,
                  ).popUntil(
                    (route) =>
                        route.isFirst,
                  );
                } catch (e) {
                  if (!context.mounted) {
                    return;
                  }

                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Could not leave match: $e',
                      ),
                    ),
                  );
                }
              },

              child: const Text(
                'LEAVE',
                style: TextStyle(
                  fontWeight:
                      FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}