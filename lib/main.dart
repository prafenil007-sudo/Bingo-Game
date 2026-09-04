import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/audio_service.dart';
import 'package:confetti/confetti.dart';

import 'firebase_options.dart';

// =============================================================
// MAIN
// =============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Load saved settings
  await AppSettings.load();

  // Start app FIRST
  runApp(
    const BingoApp(),
  );

  // Firebase Auth test AFTER app starts
  testAnonymousLogin();
}

// =============================================================
// FIREBASE AUTH TEST
// =============================================================

Future<void> testAnonymousLogin() async {
  try {
    final auth = FirebaseAuth.instance;

    if (auth.currentUser != null) {
      debugPrint(
        'AUTH ALREADY LOGIN ✅',
      );

      debugPrint(
        'PLAYER UID: ${auth.currentUser!.uid}',
      );

      return;
    }

    final result =
        await auth.signInAnonymously();

    debugPrint(
      'ANONYMOUS LOGIN SUCCESS ✅',
    );

    debugPrint(
      'PLAYER UID: ${result.user?.uid}',
    );
  } on FirebaseAuthException catch (e) {
    debugPrint(
      'AUTH ERROR CODE: ${e.code}',
    );

    debugPrint(
      'AUTH ERROR MESSAGE: ${e.message}',
    );
  } catch (e) {
    debugPrint(
      'AUTH UNKNOWN ERROR: $e',
    );
  }
}

// =============================================================
// COLORS
// =============================================================

const backgroundColor = Color(0xFF080A12);
const cardColor = Color(0xFF11131D);

const purpleColor = Color(0xFFB56CFF);
const blueColor = Color(0xFF4AA8FF);
const orangeColor = Color(0xFFFFB432);
const greenColor = Color(0xFF77D65A);

final GlobalKey<NavigatorState> appNavigatorKey =
  GlobalKey<NavigatorState>();

// =============================================================
// APP
// =============================================================

class BingoApp extends StatelessWidget {
  const BingoApp({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      navigatorKey: appNavigatorKey,

      title: 'Bingo',

      builder: (
        context,
        child,
      ) {
        return Listener(
          behavior:
              HitTestBehavior.translucent,

            onPointerDown: (_) {
              // Keep vibration global
              if (AppSettings.vibrationEnabled) {
                HapticFeedback.selectionClick();
              }
            },

          child:
              child ??
                  const SizedBox.shrink(),
        );
      },

      theme: ThemeData(
        useMaterial3: true,
        brightness:
            Brightness.dark,
        scaffoldBackgroundColor:
            backgroundColor,
      ),

      home:
          const ProfileGate(),
    );
  }
}

// =============================================================
// HELPERS
// =============================================================

Map<String, dynamic> toMap(Object? value) {
  if (value is Map) {
    final result = <String, dynamic>{};

    value.forEach((key, value) {
      result[key.toString()] = value;
    });

    return result;
  }

  return {};
}

List<int> readBoard(Object? value) {
  if (value is List) {
    return value
        .where((item) => item != null)
        .map((item) => (item as num).toInt())
        .toList();
  }

  if (value is Map) {
    final entries = value.entries.toList();

    entries.sort((a, b) {
      final first = int.tryParse(a.key.toString()) ?? 0;
      final second = int.tryParse(b.key.toString()) ?? 0;

      return first.compareTo(second);
    });

    return entries
        .map((entry) => (entry.value as num).toInt())
        .toList();
  }

  return [];
}

Set<int> readCalledNumbers(Object? value) {
  final numbers = <int>{};

  if (value is Map) {
    for (final entry in value.entries) {
      if (entry.value == true) {
        String key = entry.key.toString();

        if (key.startsWith('n')) {
          key = key.substring(1);
        }

        final number = int.tryParse(key);

        if (number != null) {
          numbers.add(number);
        }
      }
    }
  }

  return numbers;
}

int calculateCompletedLines({
  required List<int> board,
  required Set<int> calledNumbers,
  required int size,
}) {
  if (board.length != size * size) {
    return 0;
  }

  int lines = 0;

  // -------------------------
  // ROWS
  // -------------------------

  for (int row = 0; row < size; row++) {
    bool complete = true;

    for (int col = 0; col < size; col++) {
      final index = row * size + col;

      if (!calledNumbers.contains(board[index])) {
        complete = false;
        break;
      }
    }

    if (complete) {
      lines++;
    }
  }

  // -------------------------
  // COLUMNS
  // -------------------------

  for (int col = 0; col < size; col++) {
    bool complete = true;

    for (int row = 0; row < size; row++) {
      final index = row * size + col;

      if (!calledNumbers.contains(board[index])) {
        complete = false;
        break;
      }
    }

    if (complete) {
      lines++;
    }
  }

  // -------------------------
  // DIAGONAL 1
  // -------------------------

  bool diagonal1 = true;

  for (int i = 0; i < size; i++) {
    final index = i * size + i;

    if (!calledNumbers.contains(board[index])) {
      diagonal1 = false;
      break;
    }
  }

  if (diagonal1) {
    lines++;
  }

  // -------------------------
  // DIAGONAL 2
  // -------------------------

  bool diagonal2 = true;

  for (int i = 0; i < size; i++) {
    final index = i * size + (size - 1 - i);

    if (!calledNumbers.contains(board[index])) {
      diagonal2 = false;
      break;
    }
  }

  if (diagonal2) {
    lines++;
  }

  return lines;
}

// =============================================================
// ROOM SESSION
// =============================================================

class RoomSession {
  final String roomCode;
  final String playerId;
  final int size;
  final bool isHost;

  RoomSession({
    required this.roomCode,
    required this.playerId,
    required this.size,
    required this.isHost,
  });
}

// =============================================================
// ROOM SERVICE
// =============================================================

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

  // Prepare new boards.
  // They are only used when BOTH players
  // have requested a rematch.
  final newHostBoard =
      generateBoard(session.size);

  final newGuestBoard =
      generateBoard(session.size);

  final result =
      await roomRef.runTransaction(
    (currentValue) {
      final room =
          toMap(currentValue);

      if (room.isEmpty) {
        return Transaction.abort();
      }

      // Rematch only after game has finished.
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

      // Make sure this player belongs
      // to this room.
      if (session.playerId != hostId &&
          session.playerId != guestId) {
        return Transaction.abort();
      }

      // ---------------------------------
      // REMATCH READY PLAYERS
      // ---------------------------------

      final ready =
          toMap(room['rematchReady']);

      ready[session.playerId] = true;

      room['rematchReady'] = ready;

      final hostReady =
          ready[hostId] == true;

      final guestReady =
          ready[guestId] == true;

      // Only one player pressed REMATCH.
      // Keep waiting for the other player.
      if (!hostReady || !guestReady) {
        return Transaction.success(
          room,
        );
      }

      // =================================
      // BOTH PLAYERS WANT A REMATCH
      // =================================

      final players =
          toMap(room['players']);

      final hostData =
          toMap(players[hostId]);

      final guestData =
          toMap(players[guestId]);

      // Give both players fresh boards.
      hostData['board'] =
          newHostBoard;

      guestData['board'] =
          newGuestBoard;

      players[hostId] =
          hostData;

      players[guestId] =
          guestData;

      room['players'] =
          players;

      // ---------------------------------
      // RESET OLD MATCH
      // ---------------------------------

      room.remove(
        'calledNumbers',
      );

      room.remove(
        'winnerId',
      );

      room.remove(
        'rematchReady',
      );

      // Increase round.
      final oldRound =
          (room['round'] as num?)
                  ?.toInt() ??
              1;

      room['round'] =
          oldRound + 1;

      room['lastCalled'] = 0;

      // Host starts new round.
      room['currentTurn'] =
          hostId;

      // Start rematch immediately.
      room['status'] =
          'playing';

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

        return Transaction.success(room);
      },
      applyLocally: false,
    );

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
      await _rooms.child(roomCode).update({
        'status': 'finished',
      });
    }
  }
}

// =============================================================
// PLAYER PROFILE
// =============================================================

class PlayerProfile {
  static const String _nameKey = 'player_name';
  static const String _ageKey = 'player_age';
  static const String _genderKey = 'player_gender';
  static const String _profileCreatedKey = 'profile_created';

    static Future<void> saveProfile({
      required String name,
      required int age,
      String? gender,
    }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_nameKey, name);
    await prefs.setInt(_ageKey, age);
    if (gender != null) {
    await prefs.setString(
      _genderKey,
      gender,
    );
  }
    await prefs.setBool(_profileCreatedKey, true);
  }

  static Future<bool> profileExists() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_profileCreatedKey) ?? false;
  }

  static Future<String> getName() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_nameKey) ?? 'Player';
  }

  static Future<int> getAge() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getInt(_ageKey) ?? 0;
  }

  static Future<String> getGender() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_genderKey) ?? '';
  }
}


class FirebasePlayerService {
  static final DatabaseReference _users =
      FirebaseDatabase.instance.ref('users');

  static Future<void> savePlayer({
    required String name,
    required String gender,
  }) async {
    try {
      final user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint(
          'PLAYER CLOUD SAVE SKIPPED: No Firebase user',
        );
        return;
      }

      final userRef =
          _users.child(user.uid);

      final snapshot =
          await userRef.get();

      if (!snapshot.exists) {
        await userRef.set({
          'name': name,
          'gender': gender,
          'gamesPlayed': 0,
          'wins': 0,
          'losses': 0,
          'createdAt':
              ServerValue.timestamp,
        });

        debugPrint(
          'NEW FIREBASE PLAYER CREATED ✅',
        );
      } else {
        await userRef.update({
          'name': name,
          'gender': gender,
        });

        debugPrint(
          'FIREBASE PLAYER UPDATED ✅',
        );
      }
    } catch (e) {
      debugPrint(
        'FIREBASE PLAYER SAVE ERROR: $e',
      );
    }
  }
}

// =============================================================
// FIREBASE USER SERVICE
// =============================================================

class FirebaseUserService {
  static final DatabaseReference _users =
      FirebaseDatabase.instance.ref('users');

  static Future<void> createOrUpdateUser({
    required String name,
    required String gender,
  }) async {
    try {
      final user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint(
          'USER SAVE SKIPPED: Firebase user not logged in',
        );
        return;
      }

      final userRef =
          _users.child(user.uid);

      final snapshot =
          await userRef.get();

      if (!snapshot.exists) {
        await userRef.set({
          'name': name,
          'gender': gender,

          'createdAt':
              ServerValue.timestamp,

          'updatedAt':
              ServerValue.timestamp,

          'stats': {
            'gamesPlayed': 0,
            'wins': 0,
            'losses': 0,
          },
        });

        debugPrint(
          'FIREBASE USER CREATED ✅',
        );
      } else {
        await userRef.update({
          'name': name,
          'gender': gender,

          'updatedAt':
              ServerValue.timestamp,
        });

        debugPrint(
          'FIREBASE USER UPDATED ✅',
        );
      }
    } catch (e) {
      debugPrint(
        'FIREBASE USER SAVE ERROR: $e',
      );
    }
  }
}

// =============================================================
// APP SETTINGS
// =============================================================

class AppSettings {
  static const String _soundKey =
      'sound_effects_enabled';

  static const String _vibrationKey =
      'vibration_enabled';

  static bool soundEnabled = true;
  static bool vibrationEnabled = true;

  static Future<void> load() async {
    final prefs =
        await SharedPreferences.getInstance();

    soundEnabled =
        prefs.getBool(_soundKey) ?? true;

    vibrationEnabled =
        prefs.getBool(_vibrationKey) ?? true;
  }

  static Future<void> setSound(
    bool value,
  ) async {
    soundEnabled = value;

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      _soundKey,
      value,
    );
  }

  static Future<void> setVibration(
    bool value,
  ) async {
    vibrationEnabled = value;

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      _vibrationKey,
      value,
    );
  }
}

void playTouchSound() {
  if (AppSettings.soundEnabled) {
    AudioService.playTap();
  }
}

// =============================================================
// PROFILE GATE
// =============================================================

class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key});

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  bool loading = true;
  bool hasProfile = false;

  @override
  void initState() {
    super.initState();

    checkProfile();
  }

  Future<void> checkProfile() async {
    try {
      final exists =
          await PlayerProfile.profileExists();

      if (!mounted) return;

      setState(() {
        hasProfile = exists;
        loading = false;
      });
    } catch (e) {
      debugPrint(
        'PROFILE ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        hasProfile = false;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor:
            Color(0xFF080A12),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFFB56CFF),
          ),
        ),
      );
    }

    if (hasProfile) {
      return const HomePage();
    }

    return const ProfileSetupPage();
  }
}

// =============================================================
// PROFILE SETUP PAGE
// =============================================================

class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final TextEditingController nameController =
      TextEditingController();

  final TextEditingController ageController =
      TextEditingController();

  bool saving = false;

  String? selectedGender;

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();

    super.dispose();
  }

  Future<void> saveProfile() async {
    final name = nameController.text.trim();
    final ageText = ageController.text.trim();

    if (name.isEmpty) {
      showMessage('Please enter your name');
      return;
    }

    final age = int.tryParse(ageText);

    if (age == null || age <= 0 || age > 120) {
      showMessage('Please enter a valid age');
      return;
    }

    if (selectedGender == null) {
  showMessage(
    'Please select your gender',
  );
  return;
}

    setState(() {
      saving = true;
    });

    await PlayerProfile.saveProfile(
      name: name,
      age: age,
      gender: selectedGender!,
    );

    // Save cloud profile in background.
    // It will not block the app.
    FirebasePlayerService.savePlayer(
  name: name,
  gender: selectedGender!,
);

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const HomePage(),
      ),
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFFB56CFF);

    return Scaffold(
      backgroundColor: const Color(0xFF080A12),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,

          padding:
              const EdgeInsets.all(30),

          child: Column(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                color: purple,
                size: 90,
              ),

              const SizedBox(height: 25),

              const Text(
                'WELCOME TO BINGO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Create your player profile',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                ),
              ),

              const SizedBox(height: 40),

              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(
                  color: Colors.white,
                ),
                decoration: InputDecoration(
                  labelText: 'Your Name',
                  labelStyle: const TextStyle(
                    color: Colors.grey,
                  ),
                  prefixIcon: const Icon(
                    Icons.person_outline,
                    color: purple,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: Color(0xFF343746),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: purple,
                      width: 2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              TextField(
                controller: ageController,
                keyboardType: TextInputType.number,
                style: const TextStyle(
                  color: Colors.white,
                ),
                decoration: InputDecoration(
                  labelText: 'Your Age',
                  labelStyle: const TextStyle(
                    color: Colors.grey,
                  ),
                  prefixIcon: const Icon(
                    Icons.cake_outlined,
                    color: purple,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: Color(0xFF343746),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(
                      color: purple,
                      width: 2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

                // =================================
                // GENDER
                // =================================

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Gender',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: GenderOption(
                        text: 'Male',
                        icon: Icons.male_rounded,
                        selected:
                            selectedGender == 'Male',
                        onTap: () {
                          setState(() {
                            selectedGender = 'Male';
                          });
                        },
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: GenderOption(
                        text: 'Female',
                        icon: Icons.female_rounded,
                        selected:
                            selectedGender == 'Female',
                        onTap: () {
                          setState(() {
                            selectedGender = 'Female';
                          });
                        },
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: GenderOption(
                        text: 'Other',
                        icon:
                            Icons.person_outline_rounded,
                        selected:
                            selectedGender == 'Other',
                        onTap: () {
                          setState(() {
                            selectedGender = 'Other';
                          });
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 35),

              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: saving ? null : saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: saving
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : const Text(
                          'CONTINUE',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================
// SETTINGS PAGE
// =============================================================

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
  });

  @override
  State<SettingsPage> createState() =>
      _SettingsPageState();
}

class _SettingsPageState
    extends State<SettingsPage> {
  late bool soundEnabled;
  late bool vibrationEnabled;

  @override
  void initState() {
    super.initState();

    soundEnabled =
        AppSettings.soundEnabled;

    vibrationEnabled =
        AppSettings.vibrationEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          backgroundColor,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor:
            backgroundColor,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'SETTINGS',
          style: TextStyle(
            color: purpleColor,
            fontSize: 25,
            fontWeight:
                FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),

      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.fromLTRB(
            22,
            30,
            22,
            35,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // ===============================================
              // PREFERENCES TITLE
              // ===============================================

              const Text(
                'PREFERENCES',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  fontWeight:
                      FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // ===============================================
              // SOUND + VIBRATION CARD
              // ===============================================

              Container(
                decoration:
                    BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius.circular(
                    22,
                  ),
                  border: Border.all(
                    color: const Color(
                      0xFF222532,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    // SOUND
                    SwitchListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      secondary: const Icon(
                        Icons
                            .volume_up_outlined,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'Sound Effects',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      subtitle: const Padding(
                        padding:
                            EdgeInsets.only(
                          top: 4,
                        ),
                        child: Text(
                          'Button and game sounds',
                          style: TextStyle(
                            color:
                                Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      value:
                          soundEnabled,

                      activeColor:
                          purpleColor,

                      onChanged:
                          (value) async {
                        setState(() {
                          soundEnabled =
                              value;
                        });

                        await AppSettings
                            .setSound(
                          value,
                        );
                      },
                    ),

                    const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: Color(
                        0xFF292C38,
                      ),
                    ),

                    // VIBRATION
                    SwitchListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      secondary: const Icon(
                        Icons.vibration,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'Vibration',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      subtitle: const Padding(
                        padding:
                            EdgeInsets.only(
                          top: 4,
                        ),
                        child: Text(
                          'Touch haptic feedback',
                          style: TextStyle(
                            color:
                                Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      value:
                          vibrationEnabled,

                      activeColor:
                          purpleColor,

                      onChanged:
                          (value) async {
                        setState(() {
                          vibrationEnabled =
                              value;
                        });

                        await AppSettings
                            .setVibration(
                          value,
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 35,
              ),

              // ===============================================
              // MORE TITLE
              // ===============================================

              const Text(
                'MORE',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  fontWeight:
                      FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // ===============================================
              // HOW TO PLAY + ABOUT CARD
              // ===============================================

              Container(
                decoration:
                    BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius.circular(
                    22,
                  ),
                  border: Border.all(
                    color: const Color(
                      0xFF222532,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    // HOW TO PLAY
                    ListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      leading: const Icon(
                        Icons
                            .menu_book_rounded,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'How to Play',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      trailing: const Icon(
                        Icons
                            .arrow_forward_ios_rounded,
                        color:
                            Colors.grey,
                        size: 17,
                      ),

                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const HowToPlayPage(),
                          ),
                        );
                      },
                    ),

                    const Divider(
                      height: 1,
                      indent: 20,
                      endIndent: 20,
                      color: Color(
                        0xFF292C38,
                      ),
                    ),

                    // ABOUT
                    ListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),

                      leading: const Icon(
                        Icons.info_outline,
                        color:
                            purpleColor,
                        size: 30,
                      ),

                      title: const Text(
                        'About',
                        style: TextStyle(
                          color:
                              Colors.white,
                          fontSize: 17,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),

                      trailing: const Icon(
                        Icons
                            .arrow_forward_ios_rounded,
                        color:
                            Colors.grey,
                        size: 17,
                      ),

                      onTap: () {
                        playTouchSound();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const AboutPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
    class GenderOption
        extends StatelessWidget {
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
            duration:
                const Duration(
              milliseconds: 200,
            ),

            height: 72,

            decoration: BoxDecoration(
              color: selected
                  ? purpleColor.withOpacity(
                      0.15,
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
// =============================================================
// MAIN BOTTOM NAVIGATION
// =============================================================

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
  });

  @override
  State<HomePage> createState() =>
      _HomePageState();
}

class _HomePageState
    extends State<HomePage> {
  int currentIndex = 0;

  final List<Widget> pages = const [
    HomeTab(),
    ProfilePage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      body: IndexedStack(
        index: currentIndex,
        children: pages,
      ),

      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF11131D),
          border: Border(
            top: BorderSide(
              color: Color(0xFF292C38),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: currentIndex,

            backgroundColor:
                const Color(
              0xFF11131D,
            ),

            selectedItemColor:
                purpleColor,

            unselectedItemColor:
                Colors.grey,

            selectedFontSize: 12,
            unselectedFontSize: 12,

            selectedLabelStyle:
                const TextStyle(
              fontWeight:
                  FontWeight.bold,
            ),

            type:
                BottomNavigationBarType
                    .fixed,

            elevation: 0,

            onTap: (index) {
              playTouchSound();

              setState(() {
                currentIndex = index;
              });
            },

            items: const [
              BottomNavigationBarItem(
                icon: Icon(
                  Icons.home_outlined,
                ),
                activeIcon: Icon(
                  Icons.home_rounded,
                ),
                label: 'HOME',
              ),

              BottomNavigationBarItem(
                icon: Icon(
                  Icons.person_outline,
                ),
                activeIcon: Icon(
                  Icons.person,
                ),
                label: 'PROFILE',
              ),

              BottomNavigationBarItem(
                icon: Icon(
                  Icons.settings_outlined,
                ),
                activeIcon: Icon(
                  Icons.settings,
                ),
                label: 'SETTINGS',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================
// HOME PAGE
// =============================================================

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  void openMode(
    BuildContext context,
    int size,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            GameModePage(size: size),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,


      body: SafeArea(
        child: Column(
          children: [
            // -------------------------
            // HEADER
            // -------------------------

            Container(
              height: 95,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: Row(
                children: [

                  const SizedBox(
                      width: 48,
                    ),

                  const Spacer(),

                  const Text(
                    'BINGO',
                    style: TextStyle(
                      color: Color(0xFFD7B3FF),
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                    ),
                  ),

                  const Spacer(),

                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.emoji_events_outlined,
                      color: purpleColor,
                      size: 32,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              height: 1,
              margin:
                  const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              color: purpleColor,
            ),

            const SizedBox(height: 25),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: ListView(
                  padding: const EdgeInsets.only(
                    top: 10,
                    bottom: 30,
                  ),
                  children: [
                        GameCard(
                          size: 5,
                          title: 'CLASSIC',
                          subtitle: 'Numbers 1 - 25',
                          color: purpleColor,
                          onTap: () {
                            openMode(
                              context,
                              5,
                            );
                          },
                        ),

                        const SizedBox(height: 20),

                        GameCard(
                          size: 6,
                          title: 'ADVANCED',
                          subtitle: 'Numbers 1 - 36',
                          color: blueColor,
                          onTap: () {
                            openMode(
                              context,
                              6,
                            );
                          },
                        ),

                        const SizedBox(height: 20),

                        GameCard(
                          size: 7,
                          title: 'EXPERT',
                          subtitle: 'Numbers 1 - 49',
                          color: orangeColor,
                          onTap: () {
                            openMode(
                              context,
                              7,
                            );
                          },
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================
// HOME GAME CARD
// =============================================================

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
              color:
                  color.withOpacity(0.08),
              blurRadius: 16,
              spreadRadius: 1,
            ),
          ],
        ),

        child: Row(
          children: [
            // LEFT ICON
            Container(
              width: 62,
              height: 62,

              decoration: BoxDecoration(
                color: color.withOpacity(
                  0.10,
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

            const SizedBox(width: 22),

            // CENTER TEXT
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

            // RIGHT ARROW
            Icon(
              Icons
                  .arrow_forward_ios_rounded,
              color: color,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================
// GAME MODE PAGE
// =============================================================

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

// =============================================================
// MODE BUTTON
// =============================================================

class ModeButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const ModeButton({
    super.key,
    required this.text,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 65,
      child: OutlinedButton.icon(
        onPressed: onTap == null
          ? null
          : () {
              playTouchSound();
              onTap!();
            },
        icon: Icon(icon),
        label: Text(text),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(
            color: color,
          ),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// =============================================================
// JOIN ROOM PAGE
// =============================================================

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

// =============================================================
// WAITING ROOM PAGE
// =============================================================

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
      await RoomService.startGame(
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

  void openGame() {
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
                MultiplayerGamePage(
              session: widget.session,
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
          if (status == 'playing') {
            openGame();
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

// =============================================================
// MULTIPLAYER GAME
// =============================================================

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

                    const SizedBox(height: 7),

                    Text(
                    myTurn
                        ? 'Choose one uncalled number'
                        : 'Waiting for $friendName...',
                      style:
                          const TextStyle(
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
                                              .withOpacity(
                                            0.4,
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

void showLeaveMatchDialog(RoomSession session) {
  final context = appNavigatorKey.currentContext;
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
            fontWeight: FontWeight.bold,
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
                      BorderRadius.circular(14),
                ),
              ),

                onPressed: () async {
                  playTouchSound();

                  try {
                    // Tell Firebase this player left.
                    await RoomService.leaveMatch(session);

                    if (!dialogContext.mounted) return;

                    // Close LEAVE MATCH popup.
                    Navigator.pop(
                      dialogContext,
                    );

                    // Send leaving player to Home.
                    Navigator.of(context).popUntil(
                      (route) => route.isFirst,
                    );
                  } catch (e) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context)
                        .showSnackBar(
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

// =============================================================
// LINE SCORE
// =============================================================

class LineScore extends StatelessWidget {
  final String title;
  final int lines;
  final Color color;

  const LineScore({
    super.key,
    required this.title,
    required this.lines,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(15),
        border: Border.all(
          color: color,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            '$lines / 5',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}



// =============================================================
// PROFILE PAGE
// =============================================================

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() =>
      _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String name = 'Player';
  int age = 0;
  String gender = '';

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final savedName =
        await PlayerProfile.getName();

    final savedAge =
        await PlayerProfile.getAge();
    
    final savedGender =
    await PlayerProfile.getGender();
    
    if (!mounted) return;

    setState(() {
      name = savedName;
      age = savedAge;
      gender = savedGender;
      loading = false;
    });
  }

  Future<void> openEditProfile() async {
    final changed =
        await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilePage(
          currentName: name,
          currentAge: age,
        ),
      ),
    );

    if (changed == true && mounted) {
      await loadProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: backgroundColor,
        centerTitle: true,
        title: const Text(
          'PROFILE',
          style: TextStyle(
            color: purpleColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: purpleColor,
              ),
            )
          : Padding(
              padding:
                  const EdgeInsets.all(25),
              child: Column(
                children: [
                  const SizedBox(height: 30),

                  const CircleAvatar(
                    radius: 55,
                    backgroundColor:
                        purpleColor,
                    child: Icon(
                      Icons.person_rounded,
                      size: 65,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 25),

                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Age: $age',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                  
                  const SizedBox(height: 8),

                  Text(
                    'Gender: $gender',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        playTouchSound();
                        openEditProfile();
                      },
                      icon: const Icon(
                        Icons.edit_outlined,
                      ),
                      label: const Text(
                        'EDIT PROFILE',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            purpleColor,
                        foregroundColor:
                            Colors.white,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
// =============================================================
// EDIT PROFILE PAGE
// =============================================================

class EditProfilePage extends StatefulWidget {
  final String currentName;
  final int currentAge;

  const EditProfilePage({
    super.key,
    required this.currentName,
    required this.currentAge,
  });

  @override
  State<EditProfilePage> createState() =>
      _EditProfilePageState();
}

class _EditProfilePageState
    extends State<EditProfilePage> {
  late final TextEditingController
      nameController;

  late final TextEditingController
      ageController;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    nameController =
        TextEditingController(
      text: widget.currentName,
    );

    ageController =
        TextEditingController(
      text: widget.currentAge.toString(),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();

    super.dispose();
  }

  Future<void> saveProfile() async {
    final newName =
        nameController.text.trim();

    final newAge = int.tryParse(
      ageController.text.trim(),
    );

    if (newName.isEmpty) {
      showMessage(
        'Please enter your name',
      );
      return;
    }

    if (newAge == null ||
        newAge <= 0 ||
        newAge > 120) {
      showMessage(
        'Please enter a valid age',
      );
      return;
    }

    setState(() {
      saving = true;
    });

    await PlayerProfile.saveProfile(
      name: newName,
      age: newAge,
    );

    if (!mounted) return;

    Navigator.pop(
      context,
      true,
    );
  }

  void showMessage(
    String message,
  ) {
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor:
            backgroundColor,
        centerTitle: true,
        title: const Text(
          'EDIT PROFILE',
          style: TextStyle(
            color: purpleColor,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding:
            const EdgeInsets.all(25),
        child: Column(
          children: [
            const SizedBox(height: 25),

            const CircleAvatar(
              radius: 50,
              backgroundColor:
                  purpleColor,
              child: Icon(
                Icons.person_rounded,
                size: 58,
                color: Colors.white,
              ),
            ),

            const SizedBox(height: 40),

            TextField(
              controller:
                  nameController,
              textCapitalization:
                  TextCapitalization.words,
              style: const TextStyle(
                color: Colors.white,
              ),
              decoration:
                  InputDecoration(
                labelText:
                    'Player Name',
                prefixIcon:
                    const Icon(
                  Icons.person_outline,
                  color: purpleColor,
                ),
                border:
                    OutlineInputBorder(
                  borderRadius:
                      BorderRadius
                          .circular(18),
                ),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller:
                  ageController,
              keyboardType:
                  TextInputType.number,
              style: const TextStyle(
                color: Colors.white,
              ),
              decoration:
                  InputDecoration(
                labelText: 'Age',
                prefixIcon:
                    const Icon(
                  Icons.cake_outlined,
                  color: purpleColor,
                ),
                border:
                    OutlineInputBorder(
                  borderRadius:
                      BorderRadius
                          .circular(18),
                ),
              ),
            ),

            const SizedBox(height: 35),

            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: saving
                    ? null
                    : () {
                        playTouchSound();
                        saveProfile();
                      },
                style:
                    ElevatedButton
                        .styleFrom(
                  backgroundColor:
                      purpleColor,
                  foregroundColor:
                      Colors.white,
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius
                            .circular(
                      18,
                    ),
                  ),
                ),
                child: saving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                          color:
                              Colors.white,
                        ),
                      )
                    : const Text(
                        'SAVE CHANGES',
                        style:
                            TextStyle(
                          fontSize: 16,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// =============================================================
// HOW TO PLAY PAGE
// =============================================================

class HowToPlayPage
    extends StatelessWidget {
  const HowToPlayPage({
    super.key,
  });

  Widget rule(
    String number,
    String text,
  ) {
    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 18,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor:
                purpleColor,
            child: Text(
              number,
              style:
                  const TextStyle(
                color: Colors.white,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(
            width: 15,
          ),

          Expanded(
            child: Text(
              text,
              style:
                  const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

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
          'HOW TO PLAY',
          style: TextStyle(
            color: purpleColor,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding:
            const EdgeInsets.all(
          25,
        ),
        child: Column(
          children: [
            const Icon(
              Icons
                  .grid_view_rounded,
              color: purpleColor,
              size: 75,
            ),

            const SizedBox(
              height: 30,
            ),

            rule(
              '1',
              'Choose a 5 × 5, 6 × 6 or 7 × 7 Bingo board.',
            ),

            rule(
              '2',
             'Create a room or join a multiplayer room.',
            ),

            rule(
              '3',
              'Each player receives a randomly shuffled board.',
            ),

            rule(
              '4',
              'In multiplayer, players take turns choosing one number.',
            ),

            rule(
              '5',
              'When a number is called, that number is marked on both players\' boards.',
            ),

            rule(
              '6',
              'A completed row, column or diagonal counts as one line.',
            ),

            rule(
              '7',
              'The first player to complete 5 lines wins the game.',
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================
// ABOUT PAGE
// =============================================================

class AboutPage
    extends StatelessWidget {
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
                MainAxisAlignment
                    .center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration:
                    BoxDecoration(
                  color: cardColor,
                  borderRadius:
                      BorderRadius
                          .circular(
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
                  Icons
                      .grid_view_rounded,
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