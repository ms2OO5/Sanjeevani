import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:new_app/l10n/app_localizations.dart';
import 'edit profile.dart';
import 'widgets/language_picker.dart';
import 'language_manager.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'AI Screen.dart';
import 'health status.dart';

// Doctor Model for Firebase
class Doctor {
  final String id;
  final String name;
  final String subtitle;
  final String imageUrl;
  final bool isOnline;
  final double averageRating;
  final int totalReviews;
  final List<Review> reviews;

  Doctor({
    required this.id,
    required this.name,
    required this.subtitle,
    this.imageUrl = '',
    this.isOnline = false,
    this.averageRating = 0.0,
    this.totalReviews = 0,
    this.reviews = const [],
  });

  factory Doctor.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Doctor(
      id: doc.id,
      name: data['name'] ?? '',
      subtitle: data['subtitle'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      isOnline: data['isOnline'] ?? false,
      averageRating: (data['averageRating'] ?? 0.0).toDouble(),
      totalReviews: data['totalReviews'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'subtitle': subtitle,
      'imageUrl': imageUrl,
      'isOnline': isOnline,
      'averageRating': averageRating,
      'totalReviews': totalReviews,
    };
  }
}

// Review Model
class Review {
  final String id;
  final String userId;
  final String userName;
  final String doctorId;
  final double rating;
  final String comment;
  final DateTime timestamp;

  Review({
    required this.id,
    required this.userId,
    required this.userName,
    required this.doctorId,
    required this.rating,
    required this.comment,
    required this.timestamp,
  });

  factory Review.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Review(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      doctorId: data['doctorId'] ?? '',
      rating: (data['rating'] ?? 0.0).toDouble(),
      comment: data['comment'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'doctorId': doctorId,
      'rating': rating,
      'comment': comment,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

class LanguageScreenHome extends StatelessWidget {
  final String current;
  final ValueChanged<String> onChanged;
  const LanguageScreenHome({
    Key? key,
    required this.current,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final locale = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFFE4F8F0),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(top: 50, left: 12, bottom: 16),
            decoration: const BoxDecoration(
              color: Color(0xFFCCE5DB),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 6),
                Text(locale.chooseLanguage,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LanguagePicker(
              initial: current,
              onChanged: (lang) {
                onChanged(lang);
                Provider.of<LanguageScreen>(context, listen: false)
                    .setLocale(Locale(lang));
                Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
    );
  }
}

extension on LanguageScreen {
  void setLocale(Locale locale) {}
}

// Custom Medical Loading Widget with Stethoscope Animation
class MedicalLoadingWidget extends StatefulWidget {
  final String message;
  final double size;

  const MedicalLoadingWidget({
    Key? key,
    this.message = 'Loading doctors...',
    this.size = 80,
  }) : super(key: key);

  @override
  _MedicalLoadingWidgetState createState() => _MedicalLoadingWidgetState();
}

class _MedicalLoadingWidgetState extends State<MedicalLoadingWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _sweepController;

  late Animation<double> _pulseAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _sweepAnimation;

  @override
  void initState() {
    super.initState();

    // Pulse animation for heartbeat effect
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Rotate animation for stethoscope
    _rotateController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    _rotateAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _rotateController,
      curve: Curves.linear,
    ));

    // Sweep animation for scanning effect
    _sweepController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _sweepAnimation = Tween<double>(
      begin: -1.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _sweepController,
      curve: Curves.easeInOut,
    ));

    // Start animations
    _pulseController.repeat(reverse: true);
    _rotateController.repeat();
    _sweepController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _sweepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = AppLocalizations.of(context)!;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Medical Loading Animation
        AnimatedBuilder(
          animation: Listenable.merge([_pulseController, _rotateController, _sweepController]),
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Background pulse circle
                Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF4A90A4).withOpacity(0.1),
                      border: Border.all(
                        color: const Color(0xFF4A90A4).withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                  ),
                ),

                // Inner pulse circle
                Transform.scale(
                  scale: _pulseAnimation.value * 0.7,
                  child: Container(
                    width: widget.size * 0.7,
                    height: widget.size * 0.7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF4A90A4).withOpacity(0.3),
                          const Color(0xFF4A90A4).withOpacity(0.1),
                        ],
                      ),
                    ),
                  ),
                ),

                // Rotating stethoscope icon
                Transform.rotate(
                  angle: _rotateAnimation.value * 2 * 3.14159,
                  child: Icon(
                    Icons.health_and_safety,
                    size: widget.size * 0.4,
                    color: const Color(0xFF4A90A4),
                  ),
                ),

                // Scanning sweep effect
                Transform.translate(
                  offset: Offset(_sweepAnimation.value * widget.size * 0.3, 0),
                  child: Container(
                    width: 3,
                    height: widget.size * 0.6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          const Color(0xFF4A90A4).withOpacity(0.8),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // Heart pulse dots
                ...List.generate(3, (index) {
                  return Transform.translate(
                    offset: Offset(
                      (index - 1) * 15,
                      widget.size * 0.3,
                    ),
                    child: Transform.scale(
                      scale: (index == 1)
                          ? _pulseAnimation.value
                          : _pulseAnimation.value * 0.7,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red.shade400,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),

        const SizedBox(height: 20),

        // Loading text with typing effect - MULTILINGUAL
        AnimatedBuilder(
          animation: _sweepController,
          builder: (context, child) {
            int dots = ((_sweepAnimation.value + 1) * 1.5).round() % 4;
            return Text(
              locale.loadingDoctors + '.' * dots, // Using localization here
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF4A90A4),
                fontWeight: FontWeight.w500,
              ),
            );
          },
        ),
      ],
    );
  }
}

class HomeScreen extends StatefulWidget {
  final String name;
  final String phone;
  final String? email;
  final File? imageFile;
  final void Function(String newName, String? newEmail, String newPhone, File? newImage)? onProfileUpdate;

  const HomeScreen({
    Key? key,
    required this.name,
    required this.phone,
    this.email,
    this.imageFile,
    this.onProfileUpdate,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late String name;
  late String phone;
  String? email;
  File? image;
  String selectedLanguage = 'en';

  // View All/View Less functionality
  bool _showAllDoctors = false;
  bool _showAllSurveys = false;

  // Animation controllers for smooth transitions
  late AnimationController _doctorExpandController;
  late AnimationController _surveyExpandController;

  late Animation<double> _doctorExpandAnimation;
  late Animation<double> _surveyExpandAnimation;

  @override
  void initState() {
    super.initState();
    name = widget.name;
    phone = widget.phone;
    email = widget.email;
    image = widget.imageFile;

    // Initialize animation controllers
    _doctorExpandController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _surveyExpandController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _doctorExpandAnimation = CurvedAnimation(
      parent: _doctorExpandController,
      curve: Curves.easeInOut,
    );

    _surveyExpandAnimation = CurvedAnimation(
      parent: _surveyExpandController,
      curve: Curves.easeInOut,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (image != null) {
        precacheImage(FileImage(image!), context);
      }
      precacheAssets(context);
    });
  }

  @override
  void dispose() {
    _doctorExpandController.dispose();
    _surveyExpandController.dispose();
    super.dispose();
  }

  Future<void> precacheAssets(BuildContext context) async {
    final assets = [
      'assets/images/shield 1.png',
      'assets/images/Stethoscope.png',
      'assets/images/Searching for document in folders with magnifier.png',
      'assets/images/robot doctor.png',
      'assets/images/People voting on a poll or answering survey.png',
      'assets/images/survey list.png',
    ];

    for (final asset in assets) {
      try {
        await precacheImage(AssetImage(asset), context);
      } catch (e) {
        debugPrint('Failed to precache $asset: $e');
      }
    }
  }

  Future<void> _editProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          currentName: name,
          currentPhone: phone,
          currentEmail: email,
          initialImageFile: image,
          onSave: (newName, newEmail, newPhone, newImg) {
            setState(() {
              name = newName;
              email = newEmail;
              phone = newPhone;
              image = newImg;
            });
            widget.onProfileUpdate?.call(newName, newEmail, newPhone, newImg);
          },
        ),
      ),
    );
  }

  Future<void> _openLanguagePicker() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LanguageScreen(),
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      final locale = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${locale.couldNotLaunch} $url')), // MULTILINGUAL
      );
    }
  }

  // Toggle doctors view
  void _toggleDoctorsView() {
    setState(() {
      _showAllDoctors = !_showAllDoctors;
    });

    if (_showAllDoctors) {
      _doctorExpandController.forward();
    } else {
      _doctorExpandController.reverse();
    }
  }

  // Toggle surveys view
  void _toggleSurveysView() {
    setState(() {
      _showAllSurveys = !_showAllSurveys;
    });

    if (_showAllSurveys) {
      _surveyExpandController.forward();
    } else {
      _surveyExpandController.reverse();
    }
  }

  // Add review function - MULTILINGUAL
  Future<void> _addReview(Doctor doctor) async {
    final locale = AppLocalizations.of(context)!;
    double rating = 5.0;
    String comment = '';

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.rate_review, color: const Color(0xFF4A90A4)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${locale.reviewDoctor} ${doctor.name}', // MULTILINGUAL
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              locale.howWouldYouRate, // MULTILINGUAL
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),

            // Custom star rating
            StatefulBuilder(
              builder: (context, setDialogState) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          rating = (index + 1).toDouble();
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          index < rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 28,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),

            const SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                hintText: locale.writeReview, // MULTILINGUAL
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF4A90A4), width: 2),
                ),
              ),
              maxLines: 3,
              onChanged: (value) => comment = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              locale.cancel, // MULTILINGUAL
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (comment.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(locale.pleaseWriteReview), // MULTILINGUAL
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              try {
                // Add review to Firestore
                await FirebaseFirestore.instance.collection('reviews').add({
                  'userId': phone,
                  'userName': name,
                  'doctorId': doctor.id,
                  'rating': rating,
                  'comment': comment,
                  'timestamp': FieldValue.serverTimestamp(),
                });

                // Update doctor's average rating
                await _updateDoctorRating(doctor.id);
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(locale.reviewSubmittedSuccessfully), // MULTILINGUAL
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${locale.failedToSubmitReview}: $e'), // MULTILINGUAL
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4A90A4),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(locale.submitReview), // MULTILINGUAL
          ),
        ],
      ),
    );
  }

  // Update doctor rating based on reviews
  Future<void> _updateDoctorRating(String doctorId) async {
    final reviewsSnapshot = await FirebaseFirestore.instance
        .collection('reviews')
        .where('doctorId', isEqualTo: doctorId)
        .get();

    if (reviewsSnapshot.docs.isEmpty) return;

    double totalRating = 0;
    int totalReviews = reviewsSnapshot.docs.length;

    for (var doc in reviewsSnapshot.docs) {
      totalRating += (doc.data()['rating'] as num).toDouble();
    }

    double averageRating = totalRating / totalReviews;

    await FirebaseFirestore.instance
        .collection('doctors')
        .doc(doctorId)
        .update({
      'averageRating': averageRating,
      'totalReviews': totalReviews,
    });
  }

  // Helper function to get greeting based on time - MULTILINGUAL
  String getGreeting(AppLocalizations locale) {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return locale.goodMorning;
    } else if (hour < 17) {
      return locale.goodAfternoon;
    } else {
      return locale.goodEvening;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = AppLocalizations.of(context)!; // Get localization instance
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFFB8D4D8), // Exact background from image
      body: SafeArea(
        child: SingleChildScrollView(
          physics: BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Section - MULTILINGUAL
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left side - Greeting and Name
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            getGreeting(locale), // MULTILINGUAL greeting
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            name.isNotEmpty ? name : locale.username, // MULTILINGUAL
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Right side - Camera button
                    GestureDetector(
                      onTap: _editProfile,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),

                // Action Buttons Row - MULTILINGUAL
                const SizedBox(height: 24),
                Row(
                  children: [
                    // Edit Profile Button
                    Expanded(
                      child: _buildActionButton(
                        Icons.edit,
                        locale.editProfile, // MULTILINGUAL
                        _editProfile,
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Language Button
                    Expanded(
                      child: _buildActionButton(
                        Icons.language,
                        locale.language, // MULTILINGUAL
                        _openLanguagePicker,
                      ),
                    ),
                  ],
                ),

                // Quick Access Cards Section - MULTILINGUAL
                const SizedBox(height: 20),
                Row(
                  children: [
                    // Dr.AI Card - Left
                    Expanded(
                      child: _buildQuickAccessCard(
                        icon: 'assets/images/Stethoscope.png',
                        title: locale.drAI, // MULTILINGUAL
                        backgroundColor: const Color(0xFFB0C8CC),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => MitraAIScreen()),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Health Status Card - Right
                    Expanded(
                      child: _buildQuickAccessCard(
                        icon: 'assets/images/Searching for document in folders with magnifier.png',
                        title: locale.healthStatus, // MULTILINGUAL
                        backgroundColor: const Color(0xFFB0C8CC),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => HealthStatusScreen(
                                phone: phone,
                                bankData: {},
                                userName: '',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // Available Dr. Section with View All functionality - MULTILINGUAL
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      locale.availableDoctor, // MULTILINGUAL
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    GestureDetector(
                      onTap: _toggleDoctorsView,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _showAllDoctors
                              ? const Color(0xFF4A90A4).withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _showAllDoctors ? locale.viewLess : locale.viewAll, // MULTILINGUAL
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.blue[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              duration: const Duration(milliseconds: 300),
                              turns: _showAllDoctors ? 0.5 : 0,
                              child: Icon(
                                Icons.keyboard_arrow_down,
                                color: Colors.blue[600],
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Doctor Cards with View All/View Less functionality
                const SizedBox(height: 16),

                // AI Doctor (Always Pinned First) - MULTILINGUAL
                _buildAIDoctorCard(locale),

                const SizedBox(height: 12),

                // Firebase Doctors with View All functionality - MULTILINGUAL
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('doctors')
                      .orderBy('averageRating', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return MedicalLoadingWidget(
                        message: locale.loadingDoctors, // MULTILINGUAL
                        size: 80,
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return _buildEmptyState(
                        icon: Icons.medical_services,
                        title: locale.noDoctorsAvailable, // MULTILINGUAL
                        subtitle: locale.pleaseCheckBackLater, // MULTILINGUAL
                      );
                    }

                    final doctors = snapshot.data!.docs
                        .map((doc) => Doctor.fromFirestore(doc))
                        .toList();

                    // Show limited doctors based on view state
                    final displayedDoctors = _showAllDoctors
                        ? doctors
                        : doctors.take(2).toList();

                    return AnimatedSize(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeInOut,
                      child: Column(
                        children: displayedDoctors.map((doctor) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(1, 0),
                                end: Offset.zero,
                              ).animate(_doctorExpandAnimation),
                              child: _buildFirebaseDoctorCard(doctor, locale), // Pass locale
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),

                // Health Survey Section with View All functionality - MULTILINGUAL
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      locale.healthSurvey, // MULTILINGUAL
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    GestureDetector(
                      onTap: _toggleSurveysView,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _showAllSurveys
                              ? Colors.green.shade50
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _showAllSurveys ? locale.viewLess : locale.viewAll, // MULTILINGUAL
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.blue[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              duration: const Duration(milliseconds: 300),
                              turns: _showAllSurveys ? 0.5 : 0,
                              child: Icon(
                                Icons.keyboard_arrow_down,
                                color: Colors.blue[600],
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Survey Cards with View All/View Less functionality - MULTILINGUAL
                const SizedBox(height: 16),

                AnimatedSize(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  child: Column(
                    children: [
                      _buildSurveyCard(
                        locale.todayHealthSurvey, // MULTILINGUAL
                        Color(0xFF4D9B50),
                        'assets/images/People voting on a poll or answering survey.png',
                            () {},
                      ),

                      const SizedBox(height: 12),

                      _buildSurveyCard(
                        locale.recentSurveys, // MULTILINGUAL
                        Color(0xFF4D9B50),
                        'assets/images/survey list.png',
                            () {},
                      ),

                      // Additional surveys shown only when expanded
                      if (_showAllSurveys) ...[
                        const SizedBox(height: 12),
                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 1),
                            end: Offset.zero,
                          ).animate(_surveyExpandAnimation),
                          child: _buildSurveyCard(
                            locale.mentalHealthCheckup, // MULTILINGUAL
                            Color(0xFF6B73FF),
                            'assets/images/People voting on a poll or answering survey.png',
                                () {},
                          ),
                        ),

                        const SizedBox(height: 12),

                        SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 1),
                            end: Offset.zero,
                          ).animate(_surveyExpandAnimation),
                          child: _buildSurveyCard(
                            locale.fitnessAssessment, // MULTILINGUAL
                            Color(0xFFFF6B9D),
                            'assets/images/survey list.png',
                                () {},
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Bottom padding
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Empty state widget - MULTILINGUAL
  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              icon,
              size: 40,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  // Enhanced Action Button - Matching image design
  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey[300]!, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: Colors.black54),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Enhanced Quick Access Card - Matching image design exactly
  Widget _buildQuickAccessCard({
    required String icon,
    required String title,
    required Color backgroundColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          // Card container - exact dimensions from image
          Container(
            height: 100,
            width: double.infinity,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Image.asset(
                icon,
                width: 60,
                height: 60,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.local_hospital,
                    size: 60,
                    color: Colors.grey[600],
                  );
                },
              ),
            ),
          ),
          // Title below card - exact spacing from image
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // Enhanced AI Doctor Card - MULTILINGUAL
  Widget _buildAIDoctorCard(AppLocalizations locale) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MitraAIScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF4A90A4), // Exact color from image
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Doctor avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white,
                  backgroundImage: AssetImage('assets/images/robot doctor.png'),
                  onBackgroundImageError: (exception, stackTrace) {},
                  child: Icon(
                    Icons.smart_toy,
                    size: 28,
                    color: Color(0xFF4A90A4),
                  ),
                ),
                // Online indicator for AI
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // Doctor info - MULTILINGUAL
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        locale.drAI, // MULTILINGUAL
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.push_pin,
                        color: Colors.yellow[600],
                        size: 16,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    "Sanjeevani",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            // Reviews section - MULTILINGUAL
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    locale.reviews, // MULTILINGUAL
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    "4.5/5",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Enhanced Firebase Doctor Card - MULTILINGUAL
  Widget _buildFirebaseDoctorCard(Doctor doctor, AppLocalizations locale) {
    return GestureDetector(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF4A90A4), // Exact color from image
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Doctor avatar with online indicator
            Stack(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white,
                  backgroundImage: doctor.imageUrl.isNotEmpty
                      ? NetworkImage(doctor.imageUrl)
                      : null,
                  child: doctor.imageUrl.isEmpty
                      ? Text(
                    doctor.name.isNotEmpty ? doctor.name[0].toUpperCase() : "?",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A90A4),
                    ),
                  )
                      : null,
                ),
                // Online status indicator - exact position from image
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: doctor.isOnline ? Colors.green : Colors.grey,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // Doctor info - MULTILINGUAL
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        doctor.subtitle,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (doctor.isOnline) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.shade600,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            locale.online, // MULTILINGUAL
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Reviews section - MULTILINGUAL
            GestureDetector(
              onTap: () => _addReview(doctor),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      locale.reviews, // MULTILINGUAL
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${doctor.averageRating.toStringAsFixed(1)}/5",
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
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

  // Enhanced Survey Card - Matching image design exactly
  Widget _buildSurveyCard(String title, Color color, String imagePath, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon container - exact styling from image
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Image.asset(
                  imagePath,
                  width: 28,
                  height: 28,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.assignment,
                      size: 28,
                      color: color,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Title - exact styling from image
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}