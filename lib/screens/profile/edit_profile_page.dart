import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_settings.dart';
import '../../services/player_profile.dart';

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
      backgroundColor:
          backgroundColor,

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
            const SizedBox(
              height: 25,
            ),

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

            const SizedBox(
              height: 40,
            ),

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
                      BorderRadius.circular(
                    18,
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 20,
            ),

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
                      BorderRadius.circular(
                    18,
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 35,
            ),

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
                        BorderRadius.circular(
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