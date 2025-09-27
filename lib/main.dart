import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'Emergency screen.dart'; // Your Emergency Screen
import 'providers/locale_provider.dart';
import 'HomeScren.dart';
import 'help_screen.dart';
import 'Settings.dart';
import 'Emergency screen.dart'; // ensure this is imported
import 'l10n/app_localizations.dart';
import 'l10n/l10n.dart';
import 'wrapper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    ChangeNotifierProvider(
      create: (_) => LocaleProvider(),
      child: const Sanjeevani(),
    ),
  );
}

class Sanjeevani extends StatelessWidget {
  const Sanjeevani({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<LocaleProvider>(context);

    return MaterialApp(
      title: 'Sanjeevani',
      debugShowCheckedModeBanner: false,
      locale: provider.locale,
      supportedLocales: L10n.all,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const Wrapper(),
    );
  }
}

// ------------------------ MainScreen ------------------------

class MainScreen extends StatefulWidget {
  final String name;
  final String phone;
  final String? email;
  final File? imageFile;

  const MainScreen({
    Key? key,
    required this.name,
    required this.phone,
    this.email,
    this.imageFile,
  }) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with TickerProviderStateMixin {
  int _tab = 0;
  DateTime? _lastBackPress;

  late AnimationController _tabAnimationController;
  late Animation<double> _tabAnimation;

  late String name;
  late String phone;
  String? email;
  File? imageFile;

  @override
  void initState() {
    super.initState();
    name = widget.name;
    phone = widget.phone;
    email = widget.email;
    imageFile = widget.imageFile;

    _tabAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _tabAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _tabAnimationController, curve: Curves.easeInOut),
    );

    _tabAnimationController.forward();
  }

  @override
  void dispose() {
    _tabAnimationController.dispose();
    super.dispose();
  }

  Widget get _settingsScreen => SettingsScreen(
    name: name,
    phone: phone,
    email: email,
    imageFile: imageFile,
    onProfileUpdate: (newName, newEmail, newPhone, newImage) {
      setState(() {
        name = newName;
        email = newEmail;
        phone = newPhone;
        imageFile = newImage;
      });
    },
  );

  Future<bool> _onWillPop() async {
    if (_tab != 0) {
      setState(() => _tab = 0);
      _tabAnimationController.reset();
      _tabAnimationController.forward();
      return false;
    } else {
      DateTime now = DateTime.now();
      if (_lastBackPress == null ||
          now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
        _lastBackPress = now;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info, color: Colors.white),
                const SizedBox(width: 12),
                Text(AppLocalizations.of(context)!.pressBackToExit),
              ],
            ),
            backgroundColor: const Color(0xFF006796),
            behavior: SnackBarBehavior.floating,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
        return false;
      }
      return true;
    }
  }

  void _onTabTapped(int index) {
    if (_tab != index) {
      setState(() => _tab = index);
      _tabAnimationController.reset();
      _tabAnimationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    final screens = <Widget>[
      HomeScreen(
        name: name,
        phone: phone,
        email: email,
        imageFile: imageFile,
      ),
      HospitalFinderScreen(),
      HelpScreen(
        userName: name,
        userPhone: phone,
      ),
      _settingsScreen,
    ];

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: IndexedStack(
            key: ValueKey(_tab),
            index: _tab,
            children: screens,
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            child: Container(
              padding:
              const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(Icons.home_rounded, loc.home, 0),
                  _buildNavItem(Icons.emergency_rounded, loc.emergency, 1),
                  _buildNavItem(Icons.volunteer_activism_rounded, loc.help, 2),
                  _buildNavItem(Icons.settings_rounded, loc.settings, 3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    bool isSelected = _tab == index;

    return GestureDetector(
      onTap: () => _onTabTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color:
          isSelected ? const Color(0xFF7EC7DD).withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(8),
              decoration: isSelected
                  ? BoxDecoration(
                color: const Color(0xFF7EC7DD),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7EC7DD).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              )
                  : null,
              child: AnimatedScale(
                scale: isSelected ? 1.1 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : Colors.grey[600],
                  size: 24,
                ),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 12,
                color:
                isSelected ? const Color(0xFF006796) : Colors.grey[600],
                fontWeight:
                isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
