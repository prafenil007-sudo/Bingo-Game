import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_settings.dart';

import '../profile/profile_page.dart';
import '../settings/settings_page.dart';

import 'home_tab.dart';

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