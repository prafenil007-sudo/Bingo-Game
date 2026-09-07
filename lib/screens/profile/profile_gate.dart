import 'package:flutter/material.dart';

import '../../services/player_profile.dart';

import '../home/home_page.dart';
import 'profile_setup_page.dart';

class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key});

  @override
  State<ProfileGate> createState() =>
      _ProfileGateState();
}

class _ProfileGateState
    extends State<ProfileGate> {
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
          child:
              CircularProgressIndicator(
            color:
                Color(0xFFB56CFF),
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