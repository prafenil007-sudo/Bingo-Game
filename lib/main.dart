import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';

import 'core/app_colors.dart';
import 'core/app_settings.dart';
import 'core/app_navigator.dart';

import 'screens/home/home_page.dart';
import 'screens/profile/profile_gate.dart';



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
        brightness: Brightness.dark,
        scaffoldBackgroundColor:
            backgroundColor,
      ),

      routes: {
        '/home': (context) =>
            const HomePage(),
      },

      home: const ProfileGate(),
    );
  }
}