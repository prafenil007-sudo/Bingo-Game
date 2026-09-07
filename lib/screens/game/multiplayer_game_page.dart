import 'dart:math';
import 'dart:async';
import 'board_setup_page.dart';

import 'package:confetti/confetti.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_settings.dart';
import '../../core/helpers.dart';

import '../../models/room_session.dart';

import '../../services/audio_service.dart';
import '../../services/room_service.dart';

import '../../widgets/leave_match_dialog.dart';
import '../../widgets/line_score.dart';



class MultiplayerGamePage
    extends StatefulWidget {
  final RoomSession session;

  const MultiplayerGamePage({
    super.key,
    required this.session,
  });

  @override
  State<MultiplayerGamePage> createState() =>
      _MultiplayerGamePageState();
}

class _MultiplayerGamePageState
    extends State<MultiplayerGamePage> {
  bool winnerDialogShown = false;
  bool checkingWinner = false;

  bool navigatingToSetup = false;
  
  int _lastMyLines = 0;

  int _currentRound = 0;
  
  late ConfettiController _confettiController;
  

    @override
void initState() {
  super.initState();

  _confettiController = ConfettiController(
    duration: const Duration(
      seconds: 4,
    ),
  );
}

@override
void dispose() {
  _confettiController.dispose();

  super.dispose();
}

  List<int> _myBoardCache = [];
List<int> _friendBoardCache = [];

final Set<int> _calledNumbersCache = {};

  DatabaseReference get roomRef =>
      FirebaseDatabase.instance.ref(
        'rooms/${widget.session.roomCode}',
      );

      void openBoardSetup() {
  if (navigatingToSetup) {
    return;
  }

  navigatingToSetup = true;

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
            session: widget.session,
            size: widget.session.size,
          ),
        ),
      );
    },
  );
}

  Future<void> callNumber(
    int number,
  ) async {
    final success =
        await RoomService.callNumber(
      session: widget.session,
      number: number,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wait for your turn or choose another number',
          ),
        ),
      );
    }
  }
  
  void checkWinner({
    required int myLines,
    required int friendLines,
    required String friendId,
    required String? winnerId,
  }) {
    // Play a sound whenever this player's completed-line count increases.
    if (myLines > _lastMyLines) {
      if (myLines < 5) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) {
            AudioService.playLine();
          },
        );
      }

      _lastMyLines = myLines;
    }

    if (winnerId != null) {
      showWinnerDialog(
        winnerId,
      );

      return;
    }

    if (checkingWinner) {
      return;
    }

    if (myLines < 5 && friendLines < 5) {
      return;
    }

    checkingWinner = true;

    String newWinner;

    if (myLines >= 5 && friendLines >= 5) {
      newWinner = 'TIE';
    } else if (myLines >= 5) {
      newWinner = widget.session.playerId;
    } else {
      newWinner = friendId;
    }

    WidgetsBinding.instance.addPostFrameCallback(
      (_) async {
        await RoomService.setWinner(
          roomCode: widget.session.roomCode,
          winnerId: newWinner,
        );

        checkingWinner = false;
      },
    );
  }

    Future<bool> requestRematch() async {
      try {
        final success =
            await RoomService.requestRematch(
          widget.session,
        );

        return success;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(
            SnackBar(
              content: Text(
                'Rematch error: $e',
              ),
            ),
          );
        }

        return false;
      }
    }


void showWinnerDialog(
  String winnerId,
) {
  if (winnerDialogShown) {
    return;
  }

  winnerDialogShown = true;

  WidgetsBinding.instance.addPostFrameCallback(
    (_) {
      if (!mounted) {
        return;
      }

      final bool isWinner =
          winnerId ==
          widget.session.playerId;

      final bool isTie =
          winnerId == 'TIE';

      final bool isLoser =
          !isWinner && !isTie;

      String title;
      String message;

      if (isTie) {
        title = 'TIE!';
        message =
            'Both players completed the match.';

        AudioService.playLine();
      } else if (isWinner) {
        title = 'YOU WIN!';
        message =
            'Amazing! You completed 5 lines first.';

        AudioService.playWin();

        // START WINNER FIREWORKS
        _confettiController.play();
      } else {
        title = 'FRIEND WINS!';
        message =
            'Your friend completed 5 lines first.';

        AudioService.playLose();
      }

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (
          dialogContext,
        ) {
          bool rematchPressed = false;

          return StatefulBuilder(
            builder: (
              context,
              setDialogState,
            ) {
              return Stack(
                alignment:
                    Alignment.center,
                children: [

                  // =================================
                  // RESULT DIALOG
                  // =================================

                  AlertDialog(
                    backgroundColor:
                        const Color(
                      0xFF171925,
                    ),

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        24,
                      ),
                    ),

                    title: Column(
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [

                        // ===========================
                        // WINNER ANIMATION
                        // ===========================

                        if (isWinner)
                          TweenAnimationBuilder<
                              double>(
                            tween: Tween(
                              begin: 0.3,
                              end: 1.0,
                            ),
                            duration:
                                const Duration(
                              milliseconds:
                                  900,
                            ),
                            curve:
                                Curves.elasticOut,
                            builder: (
                              context,
                              value,
                              child,
                            ) {
                              return Transform
                                  .scale(
                                scale: value,
                                child: child,
                              );
                            },
                            child:
                                const Icon(
                              Icons
                                  .emoji_events_rounded,
                              color:
                                  Colors.amber,
                              size: 80,
                            ),
                          ),

                        // ===========================
                        // LOSER ANIMATION
                        // ===========================

                        if (isLoser)
                          TweenAnimationBuilder<
                              double>(
                            tween: Tween(
                              begin: 0,
                              end: 1,
                            ),
                            duration:
                                const Duration(
                              milliseconds:
                                  900,
                            ),
                            builder: (
                              context,
                              value,
                              child,
                            ) {
                              final shake =
                                  sin(
                                        value *
                                            pi *
                                            8,
                                      ) *
                                      0.08 *
                                      (1 -
                                          value);

                              return Transform
                                  .rotate(
                                angle: shake,
                                child: child,
                              );
                            },
                            child:
                                const Icon(
                              Icons
                                  .sentiment_dissatisfied_rounded,
                              color:
                                  Colors.grey,
                              size: 75,
                            ),
                          ),

                        // ===========================
                        // TIE ICON
                        // ===========================

                        if (isTie)
                          TweenAnimationBuilder<
                              double>(
                            tween: Tween(
                              begin: 0.5,
                              end: 1,
                            ),
                            duration:
                                const Duration(
                              milliseconds:
                                  600,
                            ),
                            curve:
                                Curves.elasticOut,
                            builder: (
                              context,
                              value,
                              child,
                            ) {
                              return Transform
                                  .scale(
                                scale: value,
                                child: child,
                              );
                            },
                            child:
                                const Icon(
                              Icons
                                  .handshake_rounded,
                              color:
                                  blueColor,
                              size: 75,
                            ),
                          ),

                        const SizedBox(
                          height: 18,
                        ),

                        Text(
                          title,
                          textAlign:
                              TextAlign.center,
                          style: TextStyle(
                            color: isWinner
                                ? purpleColor
                                : isLoser
                                    ? Colors
                                        .grey
                                    : blueColor,
                            fontSize: 28,
                            fontWeight:
                                FontWeight
                                    .bold,
                          ),
                        ),
                      ],
                    ),

                    content: Column(
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [
                        Text(
                          message,
                          textAlign:
                              TextAlign.center,
                          style:
                              const TextStyle(
                            color:
                                Colors.grey,
                            fontSize: 15,
                          ),
                        ),

                        if (rematchPressed) ...[
                          const SizedBox(
                            height: 22,
                          ),

                          const CircularProgressIndicator(
                            color:
                                purpleColor,
                            strokeWidth: 3,
                          ),

                          const SizedBox(
                            height: 15,
                          ),

                          const Text(
                            'Waiting for other player...',
                            textAlign:
                                TextAlign
                                    .center,
                            style:
                                TextStyle(
                              color:
                                  Colors
                                      .grey,
                            ),
                          ),
                        ],
                      ],
                    ),

                    actionsAlignment:
                        MainAxisAlignment
                            .spaceEvenly,

                    actions: [

                      // ===========================
                      // REMATCH
                      // ===========================

                      ElevatedButton.icon(
                        onPressed:
                            rematchPressed
                                ? null
                                : () async {
                                    playTouchSound();

                                    setDialogState(
                                      () {
                                        rematchPressed =
                                            true;
                                      },
                                    );

                                    final success =
                                        await requestRematch();

                                    if (!success &&
                                        dialogContext
                                            .mounted) {
                                      setDialogState(
                                        () {
                                          rematchPressed =
                                              false;
                                        },
                                      );
                                    }
                                  },

                        icon:
                            const Icon(
                          Icons
                              .refresh_rounded,
                        ),

                        label: Text(
                          rematchPressed
                              ? 'WAITING'
                              : 'REMATCH',
                        ),
                      ),

                      // ===========================
                      // HOME
                      // ===========================

                      OutlinedButton.icon(
                        onPressed: () {
                          playTouchSound();

                          Navigator.pop(
                            dialogContext,
                          );

                          Navigator.of(
                            context,
                          ).popUntil(
                            (route) =>
                                route.isFirst,
                          );
                        },

                        icon:
                            const Icon(
                          Icons
                              .home_outlined,
                        ),

                        label:
                            const Text(
                          'HOME',
                        ),
                      ),
                    ],
                  ),

                  // =================================
                  // WINNER FIREWORKS
                  // =================================

                  if (isWinner)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Align(
                          alignment:
                              Alignment
                                  .topCenter,

                          child:
                              ConfettiWidget(
                            confettiController:
                                _confettiController,

                            blastDirectionality:
                                BlastDirectionality
                                    .explosive,

                            shouldLoop:
                                false,

                            emissionFrequency:
                                0.05,

                            numberOfParticles:
                                35,

                            gravity:
                                0.22,

                            minBlastForce:
                                8,

                            maxBlastForce:
                                22,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      );
    },
  );
}

// =============================================================
// MULTIPLAYER GAME
// =============================================================



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        centerTitle: true,
        automaticallyImplyLeading: false,

        leading: IconButton(
          onPressed: () => showLeaveMatchDialog(widget.session),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: purpleColor,
          ),
        ),

        title: Text(
          '${widget.session.size} × ${widget.session.size} BINGO',
          style: const TextStyle(
            color: purpleColor,
            fontWeight: FontWeight.bold,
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
                color: purpleColor,
              ),
            );
          }

          final room = toMap(
            snapshot
                .data!.snapshot.value,
          );

          final status =
          room['status']?.toString();

// ===============================================
// REMATCH -> BOARD SETUP
// ===============================================

if (status == 'setup') {
  openBoardSetup();

  return const Center(
    child: CircularProgressIndicator(
      color: purpleColor,
    ),
  );
}

            // =======================================================
            // REMATCH / NEW ROUND DETECTION
            // =======================================================

            final firebaseRound =
                (room['round'] as num?)
                        ?.toInt() ??
                    1;

            // First time opening game
            if (_currentRound == 0) {
              _currentRound = firebaseRound;
            }

            // Firebase started a new round
            else if (firebaseRound !=
                _currentRound) {

              _currentRound =
                  firebaseRound;

              // Clear old boards
              _myBoardCache.clear();
              _friendBoardCache.clear();

              // Clear all called numbers
              _calledNumbersCache.clear();

              // Reset score/sound tracking
              _lastMyLines = 0;

              // Allow winner checking again
              checkingWinner = false;

              // Stop old winner animation
              _confettiController.stop();

              // Remember whether winner popup
              // is currently showing
              final closeWinnerDialog =
                  winnerDialogShown;

              // New round can show a new
              // winner popup later
              winnerDialogShown = false;

              // Close old result popup
              if (closeWinnerDialog) {
                WidgetsBinding.instance
                    .addPostFrameCallback(
                  (_) {
                    if (!context.mounted) return;

                    Navigator.of(
                      context,
                      rootNavigator: true,
                    ).pop();
                  },
                );
              }
            }

          final hostId =
              room['hostId']?.toString() ??
                  '';

          final guestId =
              room['guestId']?.toString() ??
                  '';

          final friendId =
              widget.session.playerId ==
                      hostId
                  ? guestId
                  : hostId;

          final players =
              toMap(room['players']);

          final myData = toMap(
            players[
                widget.session.playerId],
          );

          final friendData = toMap(
            players[friendId],
          );

          final myName =
            myData['name']?.toString() ?? 'You';

          final friendName =
          friendData['name']?.toString() ?? 'Friend';

          final firebaseMyBoard = readBoard(
            myData['board'],
          );

          final firebaseFriendBoard = readBoard(
            friendData['board'],
          );

          // Keep my board fixed once loaded
          if (_myBoardCache.isEmpty &&
              firebaseMyBoard.length ==
                  widget.session.size * widget.session.size) {
            _myBoardCache = List<int>.from(firebaseMyBoard);
          }

          // Keep friend board fixed once loaded
          if (_friendBoardCache.isEmpty &&
              firebaseFriendBoard.length ==
                  widget.session.size * widget.session.size) {
            _friendBoardCache =
                List<int>.from(firebaseFriendBoard);
          }

          // Read called numbers from Firebase
          final firebaseCalledNumbers =
              readCalledNumbers(
            room['calledNumbers'],
          );

          // IMPORTANT:
          // Never remove old called numbers
          _calledNumbersCache.addAll(
            firebaseCalledNumbers,
          );

          final myBoard = _myBoardCache;

          final friendBoard =
              _friendBoardCache;

          final calledNumbers =
              _calledNumbersCache;

          final currentTurn =
              room['currentTurn']
                  ?.toString();

          final winnerId =
              room['winnerId']
                  ?.toString();

          final lastCalled =
              (room['lastCalled']
                      as num?)
                  ?.toInt() ??
                  0;
          final turnStartedAt =
             (room['turnStartedAt']
               as num?)
               ?.toInt();        

          final myTurn =
              currentTurn ==
                  widget.session.playerId;

          final myLines =
              calculateCompletedLines(
            board: myBoard,
            calledNumbers:
                calledNumbers,
            size:
                widget.session.size,
          );

          final friendLines =
              calculateCompletedLines(
            board: friendBoard,
            calledNumbers:
                calledNumbers,
            size:
                widget.session.size,
          );

          checkWinner(
            myLines: myLines,
            friendLines: friendLines,
            friendId: friendId,
            winnerId: winnerId,
          );

          if (myBoard.isEmpty) {
            return const Center(
              child: Text(
                'Board loading...',
              ),
            );
          }

          return Column(
            children: [
              const SizedBox(height: 15),

              // -----------------------
              // ROOM
              // -----------------------

              Text(
                'ROOM ${widget.session.roomCode}',
                style: const TextStyle(
                  color: Colors.grey,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(height: 15),

              // -----------------------
              // TURN
              // -----------------------

              Container(
                margin:
                    const EdgeInsets.symmetric(
                  horizontal: 20,
                ),
                padding:
                    const EdgeInsets.all(
                  16,
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius.circular(
                    18,
                  ),
                  border: Border.all(
                    color: myTurn
                        ? greenColor
                        : purpleColor,
                  ),
                ),
                child: Column(
                  children: [
                Text(
                  myTurn
                      ? '$myName\'S TURN'
                      : '$friendName\'S TURN',
                  style: TextStyle(
                    color: myTurn
                        ? greenColor
                        : purpleColor,
                    fontSize: 20,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                _TurnCountdown(
                  session: widget.session,
                  currentTurn: currentTurn,
                  turnStartedAt:
                      turnStartedAt,
                  myTurn: myTurn,
                ),

                const SizedBox(
                  height: 10,
                ),

                Text(
                  myTurn
                      ? 'Choose one uncalled number'
                      : 'Waiting for $friendName...',
                  style: const TextStyle(
                    color: Colors.grey,
                  ),
                ),

                    if (lastCalled != 0) ...[
                      const SizedBox(
                        height: 12,
                      ),

                      Text(
                        'Last called: $lastCalled',
                        style:
                            const TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // -----------------------
              // SCORES
              // -----------------------

              Row(
                mainAxisAlignment:
                    MainAxisAlignment
                        .spaceEvenly,
                children: [
                  LineScore(
                    title: myName.toUpperCase(),
                    lines: myLines,
                    color: greenColor,
                  ),

                  LineScore(
                    title: friendName.toUpperCase(),
                    lines: friendLines,
                    color: purpleColor,
                  ),
                ],
              ),

              const SizedBox(height: 15),

              // -----------------------
              // BOARD
              // -----------------------

              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.all(
                    20,
                  ),
                  child:
                      GridView.builder(
                    itemCount:
                        myBoard.length,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount:
                          widget
                              .session.size,
                      crossAxisSpacing: 7,
                      mainAxisSpacing: 7,
                    ),
                    itemBuilder:
                        (context, index) {
                      final number =
                          myBoard[index];

                      final called =
                          calledNumbers
                              .contains(
                        number,
                      );

                      return GestureDetector(
                        onTap: () {
                          if (called) {
                            return;
                          }

                          if (!myTurn) {
                            ScaffoldMessenger
                                    .of(
                              context,
                            ).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "It's your friend's turn",
                                ),
                              ),
                            );

                            return;
                          }

                          playTouchSound();

                          callNumber(number);
                        },
                        child:
                            AnimatedContainer(
                          duration:
                              const Duration(
                            milliseconds: 180,
                          ),
                          decoration:
                              BoxDecoration(
                            color: called
                                ? purpleColor
                                : cardColor,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              10,
                            ),
                            border:
                                Border.all(
                              color: called
                                  ? Colors
                                      .white
                                  : myTurn
                                      ? purpleColor
                                      : const Color(
                                          0xFF343746,
                                        ),
                            ),
                            boxShadow:
                                called
                                    ? [
                                        BoxShadow(
                                          color: purpleColor
                                              .withValues(
                                            alpha: 0.4,
                                          ),
                                          blurRadius:
                                              10,
                                        ),
                                      ]
                                    : [],
                          ),
                          child: Center(
                            child: Text(
                              '$number',
                              style:
                                  TextStyle(
                                color: Colors
                                    .white,
                                fontWeight:
                                    FontWeight
                                        .bold,
                                fontSize: widget
                                            .session
                                            .size ==
                                        5
                                    ? 20
                                    : widget.session.size ==
                                            6
                                        ? 17
                                        : 14,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              const Padding(
                padding:
                    EdgeInsets.only(
                  bottom: 20,
                ),
                child: Text(
                  'First player to complete 5 lines wins',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
class _TurnCountdown
    extends StatefulWidget {
  final RoomSession session;
  final String? currentTurn;
  final int? turnStartedAt;
  final bool myTurn;

  const _TurnCountdown({
    required this.session,
    required this.currentTurn,
    required this.turnStartedAt,
    required this.myTurn,
  });

  @override
  State<_TurnCountdown> createState() =>
      _TurnCountdownState();
}

class _TurnCountdownState
    extends State<_TurnCountdown> {
  static const int turnDuration = 60;

  Timer? timer;

  int secondsLeft = turnDuration;

  bool autoCalling = false;

  int? handledTurnStartedAt;

  StreamSubscription<DatabaseEvent>?
    serverTimeSubscription;

int serverTimeOffset = 0;

bool serverTimeReady = false;

  @override
  void initState() {
    super.initState();

    listenToServerTime();

    timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        updateCountdown();
      },
    );
  }

  void listenToServerTime() {
  final offsetRef =
      FirebaseDatabase.instance.ref(
    '.info/serverTimeOffset',
  );

  serverTimeSubscription =
      offsetRef.onValue.listen(
    (event) {
      final value =
          event.snapshot.value;

      final offset =
          (value as num?)
                  ?.toInt() ??
              0;

      serverTimeOffset = offset;
      serverTimeReady = true;

      updateCountdown();
    },
    onError: (error) {
      debugPrint(
        'SERVER TIME ERROR: $error',
      );
    },
  );
}


  @override
  void didUpdateWidget(
    covariant _TurnCountdown oldWidget,
  ) {
    super.didUpdateWidget(
      oldWidget,
    );

    if (oldWidget.turnStartedAt !=
            widget.turnStartedAt ||
        oldWidget.currentTurn !=
            widget.currentTurn) {
      handledTurnStartedAt = null;
      autoCalling = false;

      updateCountdown();
    }
  }

  @override
  void dispose() {
    timer?.cancel();

    serverTimeSubscription?.cancel();

    super.dispose();
  }

  void updateCountdown() {
    final startedAt =
        widget.turnStartedAt;

    final currentTurn =
        widget.currentTurn;

    if (startedAt == null ||
        currentTurn == null ||
        currentTurn.isEmpty) {
      if (mounted &&
          secondsLeft !=
              turnDuration) {
        setState(() {
          secondsLeft =
              turnDuration;
        });
      }

      return;
    }

   if (!serverTimeReady) {
  return;
}

      final localNow =
          DateTime.now()
              .millisecondsSinceEpoch;

      final now =
          localNow + serverTimeOffset;

    final elapsedMilliseconds =
        now - startedAt;

    final elapsedSeconds =
        elapsedMilliseconds <= 0
            ? 0
            : elapsedMilliseconds ~/
                1000;

    int remaining =
        turnDuration -
            elapsedSeconds;

    if (remaining < 0) {
      remaining = 0;
    }

    if (remaining >
        turnDuration) {
      remaining =
          turnDuration;
    }

    if (mounted &&
        remaining != secondsLeft) {
      setState(() {
        secondsLeft = remaining;
      });
    }

    if (remaining == 0) {
      handleTimeout(
        currentTurn:
            currentTurn,
        turnStartedAt:
            startedAt,
      );
    }
  }

  Future<void> handleTimeout({
    required String currentTurn,
    required int turnStartedAt,
  }) async {
    if (autoCalling) {
      return;
    }

    if (handledTurnStartedAt ==
        turnStartedAt) {
      return;
    }

    autoCalling = true;

    handledTurnStartedAt =
        turnStartedAt;

    try {
      await RoomService.autoCallNumber(
        session:
            widget.session,
        expectedTurn:
            currentTurn,
        expectedTurnStartedAt:
            turnStartedAt,
      );
    } catch (e) {
      debugPrint(
        'AUTO CALL ERROR: $e',
      );

      // Allow another attempt if
      // Firebase/network failed.
      handledTurnStartedAt =
          null;
    } finally {
      autoCalling = false;
    }
  }

  String get timerText {
    final minutes =
        secondsLeft ~/ 60;

    final seconds =
        secondsLeft % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final warning =
        secondsLeft <= 10;

    final timerColor =
        warning
            ? Colors.redAccent
            : widget.myTurn
                ? greenColor
                : purpleColor;

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: timerColor.withValues(
          alpha: 0.12,
        ),
        borderRadius:
            BorderRadius.circular(
          13,
        ),
        border: Border.all(
          color: timerColor.withValues(
            alpha: 0.35,
          ),
        ),
      ),
      child: Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            color: timerColor,
            size: 21,
          ),

          const SizedBox(
            width: 7,
          ),

            Text(
              serverTimeReady
                  ? timerText
                  : '--:--',
            style: TextStyle(
              color: timerColor,
              fontSize: 20,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}