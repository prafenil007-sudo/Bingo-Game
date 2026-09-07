import 'package:flutter/material.dart';

import '../../services/player_profile.dart';
import '../../services/firebase_user_service.dart';
import '../../widgets/gender_option.dart';
import '../home/home_page.dart';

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

  // Save permanent user data to Firebase
  // Do not await, so profile screen is not blocked.
  FirebaseUserService.createOrUpdateUser(
    name: name,
    gender: selectedGender!,
  );

    if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const HomePage(),
      ),
      (route) => false,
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