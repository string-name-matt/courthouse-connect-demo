// lib/features/home/widgets/navigation_bar.dart

import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

class CustomNavigationBar extends StatelessWidget {
  final int? bottomNavIndex;
  final List<int> bottomNavScreenIndices;
  final Function(int index) onTabChange;
  final bool isBetaTester;

  const CustomNavigationBar({
    Key? key,
    required this.bottomNavIndex,
    required this.bottomNavScreenIndices,
    required this.onTabChange,
    required this.isBetaTester,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white.withOpacity(0.9),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: SafeArea(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: GNav(
            haptic: true,
            tabShadow: [
              BoxShadow(
                color: Colors.blueGrey.withOpacity(0.1),
                blurRadius: 5,
              ),
            ],
            curve: Curves.easeInOut,
            duration: const Duration(milliseconds: 300),
            gap: 8,
            color: Colors.grey,
            activeColor: Colors.blueGrey[800],
            iconSize: 30,
            tabBackgroundColor: Colors.blueGrey[100]!,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            tabs: const [
              GButton(icon: Icons.home, text: 'Home'),
              GButton(icon: Icons.book, text: 'Directory'),
              GButton(icon: Icons.chat, text: 'Chat'),
              GButton(icon: Icons.assignment, text: 'Forms'),
              GButton(icon: Icons.person, text: 'Profile'),
              // GButton(icon: Icons.help, text: 'Help'),
            ],
            selectedIndex: bottomNavIndex ?? 0,
            onTabChange: (index) {
              int screenIndex = bottomNavScreenIndices[index];
              onTabChange(screenIndex);
            },
          ),
        ),
      ),
    );
  }
}
