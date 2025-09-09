// lib/main_navigation.dart
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/contacts_screen.dart';
import 'screens/tips_screen.dart';
import 'screens/profile_screen.dart';

class MainNavigation extends StatefulWidget {
  final String userEmail; // 👈 email passed from auth

  const MainNavigation({super.key, required this.userEmail});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  static int _selectedIndex = 0; // Make static to preserve across rebuilds

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(userEmail: widget.userEmail), // 👈 pass to Home
      ContactsScreen(),
      TipsScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.deepPurple,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.contacts),
            label: "Contacts",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.lightbulb), label: "Tips"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}
