import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/app_colors.dart';
import '../../core/helpers.dart';

import '../../models/room_session.dart';

import '../../services/room_service.dart';

import '../../widgets/mode_button.dart';

import 'board_setup_page.dart';

class WaitingRoomPage
    extends StatefulWidget {
  final RoomSession session;

  const WaitingRoomPage({
    super.key,
    required this.session,
  });

  @override
  State<WaitingRoomPage> createState() =>
      _WaitingRoomPageState();
}

class _WaitingRoomPageState
    extends State<WaitingRoomPage> {
  bool navigating = false;
  bool starting = false;

  DatabaseReference get roomRef =>
      FirebaseDatabase.instance.ref(
        'rooms/${widget.session.roomCode}',
      );

  Future<void> startGame() async {
    setState(() {
      starting = true;
    });

    try {
    await RoomService.startBoardSetup(
      widget.session,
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
        starting = false;
      });
    }
  }

  void openBoardSetup() {
    if (navigating) {
      return;
    }

    navigating = true;

    WidgetsBinding.instance
        .addPostFrameCallback(
      (_) {
        if (!mounted) {
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                BoardSetupPage(
              session:
                  widget.session,
              size:
                  widget.session.size,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: backgroundColor,
        centerTitle: true,
        iconTheme: const IconThemeData(
          color: greenColor,
        ),
        title: const Text(
          'GAME ROOM',
          style: TextStyle(
            color: greenColor,
          ),
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: roomRef.onValue,
        builder: (
          context,
          snapshot,
        ) {
          if (!snapshot.hasData) {
            return const Center(
              child:
                  CircularProgressIndicator(
                color: greenColor,
              ),
            );
          }

          final room = toMap(
            snapshot
                .data!.snapshot.value,
          );

          final status =
              room['status']?.toString();

          final guestId =
              room['guestId']?.toString();

          final hasSecondPlayer =
              guestId != null &&
                  guestId.isNotEmpty;
          
          final hostId =
              room['hostId']?.toString() ?? '';

          final players =
              toMap(room['players']);

          final hostData =
              toMap(players[hostId]);

          final guestData =
              toMap(players[guestId]);

          final hostName =
              hostData['name']?.toString() ?? 'Host';

          final guestName =
              guestData['name']?.toString() ?? 'Waiting...';

          // Important:
          // both phones receive Firebase
          // status change.
          if (status == 'setup') {
            openBoardSetup();
          }

          return Padding(
            padding:
                const EdgeInsets.all(25),
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                const Text(
                  'ROOM CODE',
                  style: TextStyle(
                    color: Colors.grey,
                    letterSpacing: 3,
                  ),
                ),

                const SizedBox(height: 15),

                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 25,
                  ),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                    border: Border.all(
                      color: greenColor,
                    ),
                  ),
                  child: Text(
                    widget
                        .session.roomCode,
                    textAlign:
                        TextAlign.center,
                    style:
                        const TextStyle(
                      color: greenColor,
                      fontSize: 36,
                      letterSpacing: 6,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                Text(
                  '${widget.session.size} × ${widget.session.size}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 40),

                const Icon(
                  Icons.people_outline,
                  size: 75,
                  color: greenColor,
                ),

                const SizedBox(height: 15),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    // HOST NAME
                    Row(
                      children: [
                        const Icon(
                          Icons.person,
                          color: greenColor,
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Text(
                            hostName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        const Icon(
                          Icons.check_circle,
                          color: greenColor,
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // SECOND PLAYER NAME
                    Row(
                      children: [
                        Icon(
                          Icons.person,
                          color: hasSecondPlayer
                              ? greenColor
                              : Colors.grey,
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Text(
                            guestName,
                            style: TextStyle(
                              color: hasSecondPlayer
                                  ? Colors.white
                                  : Colors.grey,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        if (hasSecondPlayer)
                          const Icon(
                            Icons.check_circle,
                            color: greenColor,
                          )
                        else
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: greenColor,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

                const SizedBox(height: 35),

                if (widget.session.isHost)
                  ModeButton(
                    text: starting
                        ? 'STARTING...'
                        : hasSecondPlayer
                            ? 'START GAME'
                            : 'WAITING FOR PLAYER',
                    icon:
                        Icons.play_arrow,
                    color: greenColor,
                    onTap:
                        hasSecondPlayer &&
                                !starting
                            ? startGame
                            : null,
                  )
                else
                  const Column(
                    children: [
                      CircularProgressIndicator(
                        color: greenColor,
                      ),

                      SizedBox(height: 20),

                      Text(
                        'Waiting for host to start...',
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

