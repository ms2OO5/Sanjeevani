import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'main.dart'; // MainScreen with user data
import 'Language screen.dart'; // For new users
import 'login screen.dart'; // Fallback if profile is incomplete
import 'futuristic_splash_screen.dart'; // Import the new splash screen

class Wrapper extends StatefulWidget {
  const Wrapper({Key? key}) : super(key: key);

  @override
  State<Wrapper> createState() => _WrapperState();
}

class _WrapperState extends State<Wrapper> {
  bool _showSplash = true;
  Map<String, dynamic>? _profileData;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _startSplashAndLoadData();
  }

  void _startSplashAndLoadData() async {
    final splashDuration = const Duration(seconds: 10);
    final splashTimer = Future.delayed(splashDuration);

    // Fetch current user
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
          _profileData = doc.data();
        } else {
          _profileData = null;
        }
        _currentUser = user;
      } catch (e) {
        _profileData = null;
        _currentUser = user;
      }
    } else {
      _profileData = null;
      _currentUser = null;
    }

    // Wait for splash duration before removing splash screen
    await splashTimer;

    // Remove splash and update UI
    if (mounted) {
      setState(() {
        _showSplash = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return FuturisticSplashScreen(
        title: "Sanjeevani",
        subtitle: "Your Digital Health Buddy......",
        duration: const Duration(seconds: 12), // purely for UI display timing
        primaryColor: const Color(0x387EC7DD),
        accentColor: const Color(0xFF7EC7DD),
        backgroundColor: const Color(0x387EC7DD),
        onComplete: () {}, // no-op, we control timing manually
      );
    }

    // Splash removed: show appropriate screen immediately
    if (_currentUser != null) {
      if (_profileData != null) {
        return MainScreen(
          name: _profileData!['name'] ?? 'User',
          phone: _profileData!['phone'] ?? '',
          email: _profileData!['email'] ?? '',
          imageFile: null,
        );
      } else {
        return const LoginScreen();
      }
    } else {
      return LanguageSelectionScreen();
    }
  }
}
