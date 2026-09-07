import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../services/room_service.dart';
import '../../widgets/mode_button.dart';

import 'waiting_room_page.dart';

class JoinRoomPage extends StatefulWidget {
  final int expectedSize;

  const JoinRoomPage({
    super.key,
    required this.expectedSize,
  });

  @override
  State<JoinRoomPage> createState() =>
      _JoinRoomPageState();
}

class _JoinRoomPageState
    extends State<JoinRoomPage> {
  final controller =
      TextEditingController();

  bool loading = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> joinRoom() async {
    final code =
        controller.text.trim();

    if (code.length != 6) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Enter valid 6-character room code',
          ),
        ),
      );

      return;
    }

    setState(() {
      loading = true;
    });

    try {
      final session =
          await RoomService.joinRoom(
        code,
      );

      // Prevent joining 5×5 room from
      // 6×6 page, etc.
      if (session.size !=
          widget.expectedSize) {
        throw Exception(
          'This room is ${session.size} × ${session.size}',
        );
      }

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              WaitingRoomPage(
            session: session,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(
          SnackBar(
            content: Text(
              e
                  .toString()
                  .replaceAll(
                    'Exception: ',
                    '',
                  ),
            ),
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: backgroundColor,
        iconTheme: const IconThemeData(
          color: greenColor,
        ),
      ),
      body: Padding(
        padding:
            const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Text(
              'JOIN ${widget.expectedSize} × ${widget.expectedSize}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            TextField(
              controller: controller,
              maxLength: 6,
              textAlign: TextAlign.center,
              textCapitalization:
                  TextCapitalization
                      .characters,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                letterSpacing: 5,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'ABC123',
                hintStyle:
                    const TextStyle(
                  color: Colors.grey,
                ),
                enabledBorder:
                    OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                  borderSide:
                      const BorderSide(
                    color: greenColor,
                  ),
                ),
                focusedBorder:
                    OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                  borderSide:
                      const BorderSide(
                    color: greenColor,
                    width: 2,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            ModeButton(
              text:
                  loading ? 'JOINING...' : 'JOIN',
              icon: Icons.login,
              color: greenColor,
              onTap:
                  loading ? null : joinRoom,
            ),
          ],
        ),
      ),
    );
  }
}