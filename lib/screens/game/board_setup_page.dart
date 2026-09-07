import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/app_colors.dart';
import '../../core/helpers.dart';

import '../../models/room_session.dart';

import '../../services/room_service.dart';

import 'multiplayer_game_page.dart';

class BoardSetupPage extends StatefulWidget {
  final RoomSession session;
  final int size;

  const BoardSetupPage({
    super.key,
    required this.session,
    required this.size,
  });

  @override
  State<BoardSetupPage> createState() =>
      _BoardSetupPageState();
}

class _BoardSetupPageState
    extends State<BoardSetupPage> {
  List<int?> board = [];

  String? selectedMode;

  int nextNumber = 1;
  int secondsLeft = 60;

  bool boardReady = false;

  Timer? timer;

  StreamSubscription<DatabaseEvent>?
    roomSubscription;

bool submitting = false;
bool waitingForOpponent = false;
bool navigating = false;

  int get maxNumber =>
      widget.size * widget.size;

  Color get modeColor {
    if (widget.size == 5) {
      return purpleColor;
    }

    if (widget.size == 6) {
      return blueColor;
    }

    return orangeColor;
  }

  @override
  void initState() {
    super.initState();

    board = List<int?>.filled(
      maxNumber,
      null,
    );

    listenToRoom();
  }

  void listenToRoom() {
  final roomRef =
      FirebaseDatabase.instance.ref(
    'rooms/${widget.session.roomCode}',
  );

  roomSubscription =
      roomRef.onValue.listen(
    (event) {
      final room =
          toMap(event.snapshot.value);

      final status =
          room['status']?.toString();

      if (status == 'playing') {
        openGame();
      }
    },
  );
}

    @override
  void dispose() {
    timer?.cancel();
    roomSubscription?.cancel();
    super.dispose();
  }

void openGame() {
  if (navigating || !mounted) {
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
              MultiplayerGamePage(
            session:
                widget.session,
          ),
        ),
      );
    },
  );
}

  // =========================
  // RANDOM BOARD
  // =========================

  void generateRandomBoard() {
    timer?.cancel();

    final numbers = List<int>.generate(
      maxNumber,
      (index) => index + 1,
    );

    numbers.shuffle();

    setState(() {
      selectedMode = 'random';

      board = numbers
          .map<int?>(
            (number) => number,
          )
          .toList();

      nextNumber = maxNumber + 1;
      secondsLeft = 60;
      boardReady = true;
    });
  }

  // =========================
  // MANUAL BOARD
  // =========================

  void startManualBoard() {
    timer?.cancel();

    setState(() {
      selectedMode = 'manual';

      board = List<int?>.filled(
        maxNumber,
        null,
      );

      nextNumber = 1;
      secondsLeft = 60;
      boardReady = false;
    });

    startTimer();
  }

  void startTimer() {
    timer?.cancel();

    timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (secondsLeft <= 1) {
          timer.cancel();

          setState(() {
            secondsLeft = 0;
          });

          autoFillRemaining();

          return;
        }

        setState(() {
          secondsLeft--;
        });
      },
    );
  }

  // =========================
  // PLACE NUMBER
  // =========================

  void placeNumber(int index) {
    if (selectedMode != 'manual') {
      return;
    }

    if (boardReady) {
      return;
    }

    if (board[index] != null) {
      return;
    }

    if (nextNumber > maxNumber) {
      return;
    }

    setState(() {
      board[index] = nextNumber;
      nextNumber++;
    });

    if (nextNumber > maxNumber) {
      timer?.cancel();

      setState(() {
        boardReady = true;
      });
    }
  }

  // =========================
  // AUTO FILL AFTER TIMER
  // =========================

  void autoFillRemaining() {
    final remainingNumbers =
        List<int>.generate(
      maxNumber - nextNumber + 1,
      (index) => nextNumber + index,
    );

    remainingNumbers.shuffle();

    int numberIndex = 0;

    final newBoard =
        List<int?>.from(board);

    for (
      int i = 0;
      i < newBoard.length;
      i++
    ) {
      if (newBoard[i] == null) {
        newBoard[i] =
            remainingNumbers[numberIndex];

        numberIndex++;
      }
    }

    setState(() {
      board = newBoard;

      nextNumber = maxNumber + 1;

      boardReady = true;
    });
  }

  // =========================
  // CHANGE MODE
  // =========================

  void changeMode() {
    timer?.cancel();

    setState(() {
      selectedMode = null;

      board = List<int?>.filled(
        maxNumber,
        null,
      );

      nextNumber = 1;
      secondsLeft = 60;
      boardReady = false;
    });
  }

  // =========================
  // READY
  // =========================

  Future<void> playerReady() async {
    if (!boardReady ||
        submitting ||
        waitingForOpponent) {
      return;
    }

    final completedBoard =
        board.whereType<int>().toList();

    if (completedBoard.length !=
        maxNumber) {
      return;
    }

    final mode = selectedMode;

    if (mode == null) {
      return;
    }

    setState(() {
      submitting = true;
    });

    try {
      await RoomService.submitBoard(
        session: widget.session,
        board: completedBoard,
        setupMode: mode,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        submitting = false;
        waitingForOpponent = true;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        submitting = false;
      });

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
  // =========================
  // TIMER TEXT
  // =========================

  String get timerText {
    final minutes =
        secondsLeft ~/ 60;

    final seconds =
        secondsLeft % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  // =========================
  // UI
  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          backgroundColor,

      appBar: AppBar(
        backgroundColor:
            backgroundColor,
        elevation: 0,

        title: Text(
          '${widget.size}×${widget.size} Board Setup',
          style: const TextStyle(
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child:
            selectedMode == null
                ? buildModeSelection()
                : buildBoardSetup(),
      ),
    );
  }

  // =========================
  // MODE SELECTION
  // =========================

  Widget buildModeSelection() {
    return Padding(
      padding:
          const EdgeInsets.all(20),

      child: Column(
        children: [
          const SizedBox(
            height: 25,
          ),

          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: modeColor
                  .withValues(
                alpha: 0.15,
              ),
              shape:
                  BoxShape.circle,
            ),
            child: Icon(
              Icons.grid_view_rounded,
              color: modeColor,
              size: 36,
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          const Text(
            'SET UP YOUR BOARD',
            textAlign:
                TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Text(
            'Choose how you want numbers '
            'placed on your '
            '${widget.size}×${widget.size} board.',
            textAlign:
                TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: Colors.white
                  .withValues(
                alpha: 0.65,
              ),
            ),
          ),

          const SizedBox(
            height: 35,
          ),

          buildSetupOption(
            icon:
                Icons.shuffle_rounded,
            title:
                'RANDOM BOARD',
            subtitle:
                'Generate your board instantly',
            onTap:
              waitingForOpponent
                  ? null
                  : generateRandomBoard,
          ),

          const SizedBox(
            height: 16,
          ),

          buildSetupOption(
            icon:
                Icons.edit_rounded,
            title:
                'PLACE MANUALLY',
            subtitle:
                'Place each number yourself • 01:00',
            onTap:
                startManualBoard,
          ),

          const Spacer(),

          Text(
            'Both players can choose '
            'different setup modes.',
            textAlign:
                TextAlign.center,
            style: TextStyle(
              color: Colors.white
                  .withValues(
                alpha: 0.45,
              ),
              fontSize: 13,
            ),
          ),

          const SizedBox(
            height: 15,
          ),
        ],
      ),
    );
  }

  Widget buildSetupOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,

      child: InkWell(
        borderRadius:
            BorderRadius.circular(20),
        onTap: onTap,

        child: Container(
          width:
              double.infinity,

          padding:
              const EdgeInsets.all(
            20,
          ),

          decoration: BoxDecoration(
            color: cardColor,

            borderRadius:
                BorderRadius.circular(
              20,
            ),

            border: Border.all(
              color: modeColor
                  .withValues(
                alpha: 0.35,
              ),
            ),
          ),

          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,

                decoration:
                    BoxDecoration(
                  color: modeColor
                      .withValues(
                    alpha: 0.15,
                  ),

                  borderRadius:
                      BorderRadius
                          .circular(
                    15,
                  ),
                ),

                child: Icon(
                  icon,
                  color:
                      modeColor,
                  size: 27,
                ),
              ),

              const SizedBox(
                width: 16,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,

                  children: [
                    Text(
                      title,

                      style:
                          const TextStyle(
                        fontSize: 17,
                        fontWeight:
                            FontWeight
                                .bold,
                      ),
                    ),

                    const SizedBox(
                      height: 5,
                    ),

                    Text(
                      subtitle,

                      style:
                          TextStyle(
                        fontSize: 13,
                        color: Colors
                            .white
                            .withValues(
                          alpha:
                              0.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons
                    .arrow_forward_ios_rounded,
                color: modeColor,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================
  // BOARD SETUP SCREEN
  // =========================

  Widget buildBoardSetup() {
    return LayoutBuilder(
      builder:
          (
        context,
        constraints,
      ) {
        final availableWidth =
            constraints.maxWidth -
                32;

        final boardSize =
            math.min(
          availableWidth,
          500.0,
        );

        return SingleChildScrollView(
          padding:
              const EdgeInsets.fromLTRB(
            16,
            10,
            16,
            25,
          ),

          child: Column(
            children: [
              if (selectedMode ==
                  'manual')
                buildManualHeader()
              else
                buildRandomHeader(),

              const SizedBox(
                height: 18,
              ),

              SizedBox(
                width: boardSize,
                height: boardSize,
                child:
                    buildBoard(),
              ),

              const SizedBox(
                height: 20,
              ),

              if (selectedMode ==
                      'manual' &&
                  !boardReady)
                Text(
                  'Tap any empty square to place $nextNumber',
                  style:
                      TextStyle(
                    color:
                        Colors.white
                            .withValues(
                      alpha: 0.65,
                    ),
                    fontSize: 14,
                  ),
                ),

              if (boardReady)
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .center,

                  children: [
                    Icon(
                      Icons
                          .check_circle_rounded,
                      color:
                          greenColor,
                    ),

                    const SizedBox(
                      width: 8,
                    ),

                    const Text(
                      'BOARD COMPLETE',
                      style:
                          TextStyle(
                        fontWeight:
                            FontWeight
                                .bold,
                      ),
                    ),
                  ],
                ),

              const SizedBox(
                height: 22,
              ),

              if (selectedMode ==
                  'random')
                SizedBox(
                  width:
                      double.infinity,

                  height: 52,

                  child:
                      OutlinedButton.icon(
                    onPressed:
                        generateRandomBoard,

                    icon:
                        const Icon(
                      Icons
                          .shuffle_rounded,
                    ),

                    label:
                        const Text(
                      'GENERATE AGAIN',
                    ),
                  ),
                ),

              if (selectedMode ==
                      'random')
                const SizedBox(
                  height: 12,
                ),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed:
                        boardReady &&
                                !submitting &&
                                !waitingForOpponent
                            ? playerReady
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: modeColor,
                      foregroundColor: Colors.black,
                      disabledBackgroundColor:
                          Colors.white.withValues(
                        alpha: 0.08,
                      ),
                      disabledForegroundColor:
                          Colors.white.withValues(
                        alpha: 0.3,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          16,
                        ),
                      ),
                    ),
                    icon: const Icon(
                      Icons.check_rounded,
                    ),
                    label: Text(
                      submitting
                          ? 'SAVING...'
                          : waitingForOpponent
                              ? 'WAITING FOR OPPONENT...'
                              : 'READY',
                      style: const TextStyle(
                        fontWeight:
                            FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),

              const SizedBox(
                height: 12,
              ),

              TextButton(
                onPressed:
                    waitingForOpponent
                        ? null
                        : changeMode,

                child:
                    const Text(
                  'CHANGE SETUP MODE',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================
  // MANUAL HEADER
  // =========================

  Widget buildManualHeader() {
    return Column(
      children: [
        Row(
          mainAxisAlignment:
              MainAxisAlignment
                  .spaceBetween,

          children: [
            Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,

              children: [
                const Text(
                  'PLACE NUMBERS',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                Text(
                  '${widget.size}×${widget.size} Manual Board',
                  style:
                      TextStyle(
                    color: Colors
                        .white
                        .withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
              ],
            ),

            Container(
              padding:
                  const EdgeInsets
                      .symmetric(
                horizontal: 14,
                vertical: 9,
              ),

              decoration:
                  BoxDecoration(
                color: secondsLeft <=
                        10
                    ? Colors.red
                        .withValues(
                        alpha: 0.15,
                      )
                    : cardColor,

                borderRadius:
                    BorderRadius
                        .circular(
                  12,
                ),
              ),

              child: Row(
                children: [
                  Icon(
                    Icons
                        .timer_outlined,
                    size: 19,
                    color:
                        secondsLeft <=
                                10
                            ? Colors.redAccent
                            : modeColor,
                  ),

                  const SizedBox(
                    width: 6,
                  ),

                  Text(
                    timerText,
                    style:
                        TextStyle(
                      fontSize: 16,
                      fontWeight:
                          FontWeight
                              .bold,
                      color:
                          secondsLeft <=
                                  10
                              ? Colors.redAccent
                              : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 20,
        ),

        if (!boardReady)
          Container(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 18,
              vertical: 12,
            ),

            decoration:
                BoxDecoration(
              color: modeColor
                  .withValues(
                alpha: 0.12,
              ),

              borderRadius:
                  BorderRadius.circular(
                14,
              ),
            ),

            child: Row(
              mainAxisSize:
                  MainAxisSize.min,

              children: [
                const Text(
                  'Next Number',
                ),

                const SizedBox(
                  width: 12,
                ),

                Text(
                  '$nextNumber',
                  style:
                      TextStyle(
                    color:
                        modeColor,
                    fontSize: 26,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // =========================
  // RANDOM HEADER
  // =========================

  Widget buildRandomHeader() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,

          decoration:
              BoxDecoration(
            color: modeColor
                .withValues(
              alpha: 0.15,
            ),

            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),

          child: Icon(
            Icons.shuffle_rounded,
            color: modeColor,
          ),
        ),

        const SizedBox(
          width: 12,
        ),

        const Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment
                    .start,

            children: [
              Text(
                'RANDOM BOARD',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              Text(
                'Your numbers were shuffled automatically.',
                style: TextStyle(
                  color:
                      Colors.white54,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================
  // BOARD
  // =========================

  Widget buildBoard() {
    return GridView.builder(
      physics:
          const NeverScrollableScrollPhysics(),

      gridDelegate:
          SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount:
            widget.size,

        crossAxisSpacing: 5,
        mainAxisSpacing: 5,
      ),

      itemCount:
          board.length,

      itemBuilder:
          (
        context,
        index,
      ) {
        final number =
            board[index];

        final canTap =
            selectedMode ==
                    'manual' &&
                number == null &&
                !boardReady;

        return Material(
          color:
              Colors.transparent,

          child: InkWell(
            borderRadius:
                BorderRadius.circular(
              10,
            ),

            onTap:
                canTap
                    ? () =>
                        placeNumber(
                          index,
                        )
                    : null,

            child: AnimatedContainer(
              duration:
                  const Duration(
                milliseconds: 180,
              ),

              decoration:
                  BoxDecoration(
                color:
                    number == null
                        ? cardColor
                        : modeColor
                            .withValues(
                            alpha:
                                0.18,
                          ),

                borderRadius:
                    BorderRadius
                        .circular(
                  10,
                ),

                border: Border.all(
                  color:
                      number == null
                          ? Colors.white
                              .withValues(
                              alpha:
                                  0.12,
                            )
                          : modeColor
                              .withValues(
                              alpha:
                                  0.7,
                            ),
                ),
              ),

              child: Center(
                child:
                    number == null
                        ? null
                        : FittedBox(
                            fit:
                                BoxFit.scaleDown,

                            child:
                                Padding(
                              padding:
                                  const EdgeInsets.all(
                                4,
                              ),

                              child:
                                  Text(
                                '$number',

                                style:
                                    TextStyle(
                                  fontSize:
                                      widget.size ==
                                              7
                                          ? 16
                                          : 20,

                                  fontWeight:
                                      FontWeight
                                          .bold,

                                  color:
                                      Colors.white,
                                ),
                              ),
                            ),
                          ),
              ),
            ),
          ),
        );
      },
    );
  }
}