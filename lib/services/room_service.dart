import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../core/helpers.dart';
import '../models/room_session.dart';

import 'firebase_user_service.dart';
import 'player_profile.dart';

class RoomService {
  static final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  static final DatabaseReference _rooms =
      _database.ref('rooms');

  static final Random _random = Random();

    // -----------------------------------------------------------
  // LEAVE MATCH
  // -----------------------------------------------------------

  static Future<void> leaveMatch(
    RoomSession session,
  ) async {
    final roomRef = _rooms.child(session.roomCode);

    await roomRef.runTransaction(
      (currentValue) {
        final room = toMap(currentValue);

        if (room.isEmpty) {
          return Transaction.abort();
        }

        final hostId = room['hostId']?.toString();
        final guestId = room['guestId']?.toString();

        if (hostId == null || guestId == null || guestId.isEmpty) {
          return Transaction.abort();
        }

        String winnerId;
        if (session.playerId == hostId) {
          winnerId = guestId;
        } else if (session.playerId == guestId) {
          winnerId = hostId;
        } else {
          return Transaction.abort();
        }

        room['winnerId'] = winnerId;
        room['status'] = 'finished';
        room['leaveReason'] = 'opponent_left';
        room['leftPlayerId'] = session.playerId;

        return Transaction.success(room);
      },
      applyLocally: false,
    );
  }

// -----------------------------------------------------------
// REQUEST REMATCH
// -----------------------------------------------------------

static Future<bool> requestRematch(
  RoomSession session,
) async {
  final roomRef =
      _rooms.child(session.roomCode);

  final result =
      await roomRef.runTransaction(
    (currentValue) {
      final room =
          toMap(currentValue);

      if (room.isEmpty) {
        return Transaction.abort();
      }

      if (room['status'] != 'finished') {
        return Transaction.abort();
      }

      final hostId =
          room['hostId']?.toString();

      final guestId =
          room['guestId']?.toString();

      if (hostId == null ||
          guestId == null ||
          guestId.isEmpty) {
        return Transaction.abort();
      }

      if (session.playerId != hostId &&
          session.playerId != guestId) {
        return Transaction.abort();
      }

      // ---------------------------------
      // REMATCH REQUESTS
      // ---------------------------------

      final ready =
          toMap(room['rematchReady']);

      ready[session.playerId] = true;

      room['rematchReady'] = ready;

      final hostWantsRematch =
          ready[hostId] == true;

      final guestWantsRematch =
          ready[guestId] == true;

      // One player is still waiting.
      if (!hostWantsRematch ||
          !guestWantsRematch) {
        return Transaction.success(
          room,
        );
      }

      // =================================
      // BOTH PLAYERS WANT REMATCH
      // =================================

      final players =
          Map<String, dynamic>.from(
        toMap(room['players']),
      );

      final hostData =
          Map<String, dynamic>.from(
        toMap(players[hostId]),
      );

      final guestData =
          Map<String, dynamic>.from(
        toMap(players[guestId]),
      );

      // Remove old boards.
      // Players must choose Random/Manual again.
      hostData.remove('board');
      hostData.remove('setupMode');
      hostData['ready'] = false;

      guestData.remove('board');
      guestData.remove('setupMode');
      guestData['ready'] = false;

      players[hostId] = hostData;
      players[guestId] = guestData;

      room['players'] = players;

      // Reset board-ready states.
      room['hostReady'] = false;
      room['guestReady'] = false;

      // Remove previous match information.
      room.remove('calledNumbers');
      room.remove('winnerId');
      room.remove('rematchReady');
      room.remove('currentTurn');
      room.remove('turnStartedAt');
      room.remove('leaveReason');
      room.remove('leftPlayerId');

      room['lastCalled'] = 0;

      // New round.
      final oldRound =
          (room['round'] as num?)
                  ?.toInt() ??
              1;

      room['round'] =
          oldRound + 1;

      // IMPORTANT:
      // Go back to board setup,
      // NOT directly to playing.
      room['status'] = 'setup';

      return Transaction.success(
        room,
      );
    },
    applyLocally: false,
  );

  return result.committed;
}

  // -----------------------------------------------------------
  // RANDOM ROOM CODE
  // -----------------------------------------------------------

  static String generateRoomCode() {
    const characters =
        'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

    return List.generate(
      6,
      (_) => characters[
        _random.nextInt(characters.length)
      ],
    ).join();
  }

  // -----------------------------------------------------------
  // RANDOM BOARD
  // -----------------------------------------------------------

  static List<int> generateBoard(int size) {
    final total = size * size;

    final numbers = List.generate(
      total,
      (index) => index + 1,
    );

    numbers.shuffle();

    return numbers;
  }

  // -----------------------------------------------------------
  // PLAYER ID
  // -----------------------------------------------------------

  static Future<String> generatePlayerId() async {
    final auth = FirebaseAuth.instance;

    User? user = auth.currentUser;

    if (user == null) {
      final result =
          await auth.signInAnonymously();

      user = result.user;
    }

    if (user == null) {
      throw Exception(
        'Could not create player ID',
      );
    }

    debugPrint(
      'MULTIPLAYER PLAYER UID: ${user.uid}',
    );

    return user.uid;
  }

  // -----------------------------------------------------------
  // CREATE ROOM
  // -----------------------------------------------------------
  
  static Future<RoomSession> createRoom(int size) async {
    final playerName = await PlayerProfile.getName();

    for (int attempt = 0; attempt < 20; attempt++) {
      final roomCode = generateRoomCode();

      final roomRef = _rooms.child(roomCode);

      final snapshot = await roomRef.get();

      // Make sure random code is not already being used.
      if (!snapshot.exists) {
        final playerId =
    await generatePlayerId();

        final board = generateBoard(size);

        await roomRef.set({
          'size': size,
          'status': 'waiting',

          'round': 1,

          'hostId': playerId,
          'hostName': playerName,

          'createdAt': ServerValue.timestamp,

                  'players': {
            playerId: {
              'name': playerName,
              'board': board,
            },
          },
        });

        return RoomSession(
          roomCode: roomCode,
          playerId: playerId,
          size: size,
          isHost: true,
        );
      }
    }

    throw Exception(
      'Could not create room. Please try again.',
    );
  }

  // -----------------------------------------------------------
  // JOIN ROOM
  // -----------------------------------------------------------
  
  static Future<RoomSession> joinRoom(
    String roomCode,
  ) async {
    final playerName = await PlayerProfile.getName();

    final code = roomCode.trim().toUpperCase();

    final roomRef = _rooms.child(code);

    final snapshot = await roomRef.get();

    if (!snapshot.exists) {
      throw Exception('Room not found');
    }

    final room = toMap(snapshot.value);

    final status = room['status']?.toString();

    if (status == 'playing') {
      throw Exception(
        'Game already started',
      );
    }

    if (status == 'finished') {
      throw Exception(
        'This game has already finished',
      );
    }

    final existingGuest =
        room['guestId']?.toString();

    if (existingGuest != null &&
        existingGuest.isNotEmpty) {
      throw Exception(
        'Room already has 2 players',
      );
    }

    final size =
        (room['size'] as num).toInt();

    final playerId = await generatePlayerId();

    final board = generateBoard(size);

    await roomRef.update({
      'guestId': playerId,
      'guestName': playerName,

      'status': 'ready',

      'players/$playerId': {
        'name': playerName,
        'board': board,
      },
    });

    return RoomSession(
      roomCode: code,
      playerId: playerId,
      size: size,
      isHost: false,
    );
  }


    static Future<void> startBoardSetup(
      RoomSession session,
    ) async {
      final roomRef =
          _rooms.child(session.roomCode);

      final snapshot =
          await roomRef.get();

      final room =
          toMap(snapshot.value);

      final hostId =
          room['hostId']?.toString();

      final guestId =
          room['guestId']?.toString();

      if (hostId != session.playerId) {
        throw Exception(
          'Only host can start the game',
        );
      }

      if (guestId == null ||
          guestId.isEmpty) {
        throw Exception(
          'Wait for Player 2',
        );
      }

      await roomRef.update({
        'status': 'setup',
        'hostReady': false,
        'guestReady': false,
      });

      debugPrint(
        'BOARD SETUP STARTED ✅',
      );
    }

    static Future<void> submitBoard({
      required RoomSession session,
      required List<int> board,
      required String setupMode,
    }) async {
      final maxNumber =
          session.size * session.size;

      if (board.length != maxNumber) {
        throw Exception(
          'Board is not complete',
        );
      }

      final numbers = board.toSet();

      if (numbers.length != maxNumber) {
        throw Exception(
          'Board contains duplicate numbers',
        );
      }

      for (int number = 1;
          number <= maxNumber;
          number++) {
        if (!numbers.contains(number)) {
          throw Exception(
            'Board contains invalid numbers',
          );
        }
      }

      final roomRef =
          _rooms.child(session.roomCode);

      final result =
          await roomRef.runTransaction(
        (currentValue) {
          final room =
              toMap(currentValue);

          if (room.isEmpty) {
            return Transaction.abort();
          }

          if (room['status'] != 'setup') {
            return Transaction.abort();
          }

          final hostId =
              room['hostId']?.toString();

          final guestId =
              room['guestId']?.toString();

          if (session.playerId != hostId &&
              session.playerId != guestId) {
            return Transaction.abort();
          }

          final players =
              Map<String, dynamic>.from(
            toMap(room['players']),
          );

          final playerData =
              Map<String, dynamic>.from(
            toMap(
              players[session.playerId],
            ),
          );

          playerData['board'] = board;
          playerData['setupMode'] =
              setupMode;
          playerData['ready'] = true;

          players[session.playerId] =
              playerData;

          room['players'] = players;

          if (session.playerId ==
              hostId) {
            room['hostReady'] = true;
          } else {
            room['guestReady'] = true;
          }

          final hostReady =
              room['hostReady'] == true;

          final guestReady =
              room['guestReady'] == true;

          if (hostReady && guestReady) {
            room['status'] = 'playing';

            // Player 1 starts.
            room['currentTurn'] =
                hostId;

            room['lastCalled'] = 0;

            room['turnStartedAt'] =
                ServerValue.timestamp;

            // Clean old round data if present.
            room.remove('winnerId');
            room.remove('calledNumbers');
          }

          return Transaction.success(
            room,
          );
        },
      );

      if (!result.committed) {
        throw Exception(
          'Could not save board. Please try again.',
        );
      }

      debugPrint(
        'PLAYER BOARD SAVED ✅',
      );
    }
    
  // -----------------------------------------------------------
  // START GAME
  // -----------------------------------------------------------

  static Future<void> startGame(
    RoomSession session,
  ) async {
    final roomRef =
        _rooms.child(session.roomCode);

    final snapshot = await roomRef.get();

    final room = toMap(snapshot.value);

    final hostId =
        room['hostId']?.toString();

    final guestId =
        room['guestId']?.toString();

    if (hostId != session.playerId) {
      throw Exception(
        'Only host can start the game',
      );
    }

    if (guestId == null ||
        guestId.isEmpty) {
      throw Exception(
        'Wait for Player 2',
      );
    }

    await roomRef.update({
      'status': 'playing',

      // Player 1 starts.
      'currentTurn': hostId,

      'lastCalled': 0,
    });
  }

  // -----------------------------------------------------------
  // CALL NUMBER
  // -----------------------------------------------------------

  static Future<bool> callNumber({
    required RoomSession session,
    required int number,
  }) async {
    final roomRef =
        _rooms.child(session.roomCode);

    final result =
        await roomRef.runTransaction(
      (currentValue) {
        final room = toMap(currentValue);

        if (room.isEmpty) {
          return Transaction.abort();
        }

        if (room['status'] != 'playing') {
          return Transaction.abort();
        }

        final currentTurn =
            room['currentTurn']?.toString();

        // Important:
        // only the player whose turn it is
        // can call a number.
        if (currentTurn != session.playerId) {
          return Transaction.abort();
        }

        final called =
            toMap(room['calledNumbers']);

        final key = 'n$number';

        // Number already called.
        if (called.containsKey(key)) {
          return Transaction.abort();
        }

        final hostId =
            room['hostId']?.toString();

        final guestId =
            room['guestId']?.toString();

        if (hostId == null ||
            guestId == null) {
          return Transaction.abort();
        }

        // Add called number.
        called[key] = true;

        room['calledNumbers'] = called;

        room['lastCalled'] = number;

        // Change turn.
        if (session.playerId == hostId) {
          room['currentTurn'] = guestId;
        } else {
          room['currentTurn'] = hostId;
        }

        room['turnStartedAt'] =
            ServerValue.timestamp;

        return Transaction.success(room);
      },
      applyLocally: false,
    );

    return result.committed;
  }
  
  // -----------------------------------------------------------
// AUTO CALL NUMBER AFTER TURN TIMEOUT
// -----------------------------------------------------------

static Future<bool> autoCallNumber({
  required RoomSession session,
  required String expectedTurn,
  required int expectedTurnStartedAt,
}) async {
  final roomRef =
      _rooms.child(session.roomCode);

  final random = Random();

  final result =
      await roomRef.runTransaction(
    (currentValue) {
      final room =
          toMap(currentValue);

      if (room.isEmpty) {
        return Transaction.abort();
      }

      if (room['status'] != 'playing') {
        return Transaction.abort();
      }

      final hostId =
          room['hostId']?.toString();

      final guestId =
          room['guestId']?.toString();

      if (hostId == null ||
          guestId == null ||
          guestId.isEmpty) {
        return Transaction.abort();
      }

      // Only players inside this room
      // are allowed to trigger timeout.
      if (session.playerId != hostId &&
          session.playerId != guestId) {
        return Transaction.abort();
      }

      final currentTurn =
          room['currentTurn']?.toString();

      final turnStartedAt =
          (room['turnStartedAt'] as num?)
              ?.toInt();

      // The turn must still be the same turn
      // that reached 00:00.
      //
      // This prevents:
      // manual tap + automatic tap
      // happening at the same time.
      if (currentTurn != expectedTurn ||
          turnStartedAt !=
              expectedTurnStartedAt) {
        return Transaction.abort();
      }

      final size =
          (room['size'] as num?)
                  ?.toInt() ??
              session.size;

      final maxNumber =
          size * size;

      final called =
          toMap(
        room['calledNumbers'],
      );

      final availableNumbers =
          <int>[];

      for (int number = 1;
          number <= maxNumber;
          number++) {
        final key =
            'n$number';

        if (!called.containsKey(key)) {
          availableNumbers.add(
            number,
          );
        }
      }

      // Nothing left to call.
      if (availableNumbers.isEmpty) {
        return Transaction.abort();
      }

      // Choose one unused number randomly.
      final selectedNumber =
          availableNumbers[
        random.nextInt(
          availableNumbers.length,
        )
      ];

      final selectedKey =
          'n$selectedNumber';

      called[selectedKey] = true;

      room['calledNumbers'] =
          called;

      room['lastCalled'] =
          selectedNumber;

      // Change turn.
      if (currentTurn == hostId) {
        room['currentTurn'] =
            guestId;
      } else {
        room['currentTurn'] =
            hostId;
      }

      // Give next player a fresh
      // 60-second turn.
      room['turnStartedAt'] =
          ServerValue.timestamp;

      return Transaction.success(
        room,
      );
    },
    applyLocally: false,
  );

  if (result.committed) {
    debugPrint(
      'AUTO NUMBER CALLED ✅',
    );
  }

  return result.committed;
}

  // -----------------------------------------------------------
  // SET WINNER
  // -----------------------------------------------------------

  static Future<void> setWinner({
    required String roomCode,
    required String winnerId,
  }) async {
    final winnerRef =
        _rooms.child(roomCode).child('winnerId');

    final result =
        await winnerRef.runTransaction(
      (currentValue) {
        // Winner already saved.
        if (currentValue != null) {
          return Transaction.abort();
        }

        return Transaction.success(
          winnerId,
        );
      },
      applyLocally: false,
    );

    if (result.committed) {
      final roomRef =
          _rooms.child(roomCode);

      // Finish the game first.
      await roomRef.update({
        'status': 'finished',
      });

      try {
        // Read both player IDs.
        final snapshot =
            await roomRef.get();

        final room =
            toMap(snapshot.value);

        final hostId =
            room['hostId']?.toString();

        final guestId =
            room['guestId']?.toString();

        if (hostId == null ||
            guestId == null ||
            guestId.isEmpty) {
          debugPrint(
            'STATS SKIPPED: Player IDs missing',
          );
          return;
        }

        String? loserId;

        if (winnerId == hostId) {
          loserId = guestId;
        } else if (winnerId == guestId) {
          loserId = hostId;
        }

        if (loserId == null) {
          debugPrint(
            'STATS SKIPPED: Winner not in room',
          );
          return;
        }

        await FirebaseUserService.recordGameResult(
          winnerId: winnerId,
          loserId: loserId,
        );
      } catch (e) {
        debugPrint(
          'MATCH STATS ERROR: $e',
        );
      }
    }
  }
}