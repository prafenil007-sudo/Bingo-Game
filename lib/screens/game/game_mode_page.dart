import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../services/room_service.dart';
import '../../widgets/mode_button.dart';

import 'join_room_page.dart';
import 'waiting_room_page.dart';

class GameModePage extends StatefulWidget {
  final int size;

  const GameModePage({
    super.key,
    required this.size,
  });

  @override
  State<GameModePage> createState() =>
      _GameModePageState();
}

class _GameModePageState
    extends State<GameModePage> {
  bool loading = false;

  Color get modeColor {
    if (widget.size == 5) {
      return purpleColor;
    }

    if (widget.size == 6) {
      return blueColor;
    }

    return orangeColor;
  }

  Future<void> createRoom() async {
    setState(() {
      loading = true;
    });

    try {
      final session =
          await RoomService.createRoom(
        widget.size,
      );

      if (!mounted) {
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              WaitingRoomPage(
            session: session,
          ),
        ),
      );
    } catch (e) {
      showError(e.toString());
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  void showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          message.replaceAll(
            'Exception: ',
            '',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: backgroundColor,
        centerTitle: true,
        iconTheme: IconThemeData(
          color: modeColor,
        ),
        title: Text(
          '${widget.size} × ${widget.size}',
          style: TextStyle(
            color: modeColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding:
            const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              Icons.grid_view_rounded,
              size: 100,
              color: modeColor,
            ),

            const SizedBox(height: 40),

            ModeButton(
              text: 'CREATE ROOM',
              icon:
                  Icons.add_circle_outline,
              color: greenColor,
              onTap:
                  loading ? null : createRoom,
            ),

            const SizedBox(height: 18),

            ModeButton(
              text: 'JOIN ROOM',
              icon: Icons.login_rounded,
              color: greenColor,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        JoinRoomPage(
                      expectedSize:
                          widget.size,
                    ),
                  ),
                );
              },
            ),

            if (loading) ...[
              const SizedBox(height: 30),
              const CircularProgressIndicator(
                color: greenColor,
              ),
            ],
          ],
        ),
      ),
    );
  }
}