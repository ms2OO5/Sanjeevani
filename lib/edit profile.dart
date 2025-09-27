import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';

class EditProfileScreen extends StatefulWidget {
  final String currentName;
  final String currentPhone;
  final String? currentEmail;
  final File? initialImageFile;
  final Function(String, String?, String, File?) onSave;

  const EditProfileScreen({
    Key? key,
    required this.currentName,
    required this.currentPhone,
    this.currentEmail,
    this.initialImageFile,
    required this.onSave,
  }) : super(key: key);

  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with TickerProviderStateMixin {

  late TextEditingController _nameController;
  late TextEditingController _birthdateController;
  late TextEditingController _emailController;
  late AnimationController _saveAnimationController;
  late AnimationController _imageAnimationController;

  String _selectedGender = 'Male';
  File? _imageFile;
  String _selectedRegion = 'Punjab/India';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _birthdateController = TextEditingController();
    _emailController = TextEditingController(text: widget.currentEmail ?? '');
    _imageFile = widget.initialImageFile;

    // Initialize animations
    _saveAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 600),
    );

    _imageAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300),
    );

    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthdateController.dispose();
    _emailController.dispose();
    _saveAnimationController.dispose();
    _imageAnimationController.dispose();
    super.dispose();
  }

  // ENHANCED: Load user data with better error handling
  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (doc.exists && mounted) {
          final data = doc.data()!;
          setState(() {
            _birthdateController.text = data['birthdate'] ?? '';
            _selectedGender = data['gender'] ?? 'Male';
            _selectedRegion = data['region'] ?? 'Punjab/India';
            _profileImageUrl = data['profileImageUrl'];
          });
        }
      }
    } catch (e) {
      print('Error loading user data: $e');
      _showErrorSnackBar('Failed to load profile data');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ENHANCED: Better permission handling
  Future<bool> _requestPermission(Permission permission) async {
    final status = await permission.request();
    if (status.isPermanentlyDenied) {
      _showPermissionDialog();
      return false;
    }
    return status.isGranted;
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.orange.shade600),
            SizedBox(width: 12),
            Text('Permission Required'),
          ],
        ),
        content: Text('Camera/Gallery permission is needed to update your profile picture. Please enable it in app settings.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await openAppSettings();
            },
            child: Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // ENHANCED: Image picker with loading states
  Future<void> _pickImage(ImageSource source) async {
    try {
      final permission = source == ImageSource.camera
          ? Permission.camera
          : Permission.photos;

      if (await _requestPermission(permission)) {
        _imageAnimationController.forward();

        final pickedFile = await ImagePicker().pickImage(
          source: source,
          maxWidth: 800,
          maxHeight: 800,
          imageQuality: 85,
        );

        if (pickedFile != null && mounted) {
          setState(() {
            _imageFile = File(pickedFile.path);
          });
          _imageAnimationController.reverse();
        }
      }
    } catch (e) {
      print('Error picking image: $e');
      _showErrorSnackBar('Failed to pick image');
    }
  }

  // NEW: Upload image to Firebase Storage
  Future<String?> _uploadProfileImage() async {
    if (_imageFile == null) return null;

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return null;

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child('$uid.jpg');

      final uploadTask = storageRef.putFile(_imageFile!);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      _showErrorSnackBar('Failed to upload profile picture');
      return null;
    }
  }

  // ENHANCED: Show image picker with better UI
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                margin: EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Choose Profile Picture',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),

              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.camera_alt, color: Colors.blue.shade600),
                ),
                title: Text('Take Photo'),
                subtitle: Text('Use camera to take a new picture'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),

              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.photo_library, color: Colors.green.shade600),
                ),
                title: Text('Choose from Gallery'),
                subtitle: Text('Select from your photo library'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),

              if (_imageFile != null || _profileImageUrl != null)
                ListTile(
                  leading: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.delete, color: Colors.red.shade600),
                  ),
                  title: Text('Remove Picture'),
                  subtitle: Text('Delete current profile picture'),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _imageFile = null;
                      _profileImageUrl = null;
                    });
                  },
                ),

              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ENHANCED: Date picker with better validation
  Future<void> _selectBirthdate() async {
    final DateTime now = DateTime.now();
    final DateTime initialDate = _birthdateController.text.isNotEmpty
        ? DateFormat('dd-MM-yyyy').parse(_birthdateController.text)
        : DateTime(now.year - 25);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(DateTime(1900)) ? DateTime(1900) : initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Color(0xFF7EC7DD),
              onPrimary: Colors.white,
              surface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _birthdateController.text = DateFormat('dd-MM-yyyy').format(picked);
      });
    }
  }

  // ENHANCED: Save with better validation and feedback
  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      _showErrorSnackBar('Name cannot be empty');
      return;
    }

    setState(() => _isSaving = true);
    _saveAnimationController.forward();

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        _showErrorSnackBar('User not authenticated');
        return;
      }

      // Upload image if changed
      String? imageUrl = _profileImageUrl;
      if (_imageFile != null) {
        imageUrl = await _uploadProfileImage();
      }

      // Update Firestore
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': _nameController.text.trim(),
        'region': _selectedRegion,
        'birthdate': _birthdateController.text.trim(),
        'gender': _selectedGender,
        'phone': widget.currentPhone,
        'email': _emailController.text.trim(),
        'profileImageUrl': imageUrl,
        'hasAvatar': imageUrl != null,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update authentication email if changed
      if (_emailController.text.trim().isNotEmpty &&
          _emailController.text.trim() != widget.currentEmail) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await user.updateEmail(_emailController.text.trim());
        }
      }

      // Call parent callback
      widget.onSave(
        _nameController.text.trim(),
        _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : null,
        widget.currentPhone,
        _imageFile,
      );

      _showSuccessSnackBar('Profile updated successfully!');

      // Delay navigation to show success message
      await Future.delayed(Duration(milliseconds: 1500));
      if (mounted) {
        Navigator.pop(context);
      }

    } catch (e) {
      print('Error saving profile: $e');
      _showErrorSnackBar('Failed to update profile: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
        _saveAnimationController.reverse();
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ENHANCED: Profile image widget with loading state
  Widget _buildProfileImage() {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        AnimatedContainer(
          duration: Duration(milliseconds: 300),
          child: CircleAvatar(
            radius: 60,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: _imageFile != null
                ? FileImage(_imageFile!)
                : (_profileImageUrl != null
                ? NetworkImage(_profileImageUrl!) as ImageProvider
                : null),
            child: (_imageFile == null && _profileImageUrl == null)
                ? Icon(Icons.person, size: 60, color: Colors.grey.shade400)
                : null,
          ),
        ),

        // Camera button with animation
        Positioned(
          bottom: 4,
          right: 4,
          child: GestureDetector(
            onTap: _showImagePicker,
            child: AnimatedBuilder(
              animation: _imageAnimationController,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1.0 + (_imageAnimationController.value * 0.1),
                  child: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Color(0xFF7EC7DD),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.camera_alt,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Loading overlay
        if (_imageAnimationController.isAnimating)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.shortestSide >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFFE7EBF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE7EBF7),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: Colors.black87),
        ),
        title: Text(
          loc.editProfile,
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: isTablet ? 22 : 20,
          ),
        ),
      ),
      body: _isLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF7EC7DD)),
            ),
            SizedBox(height: 16),
            Text('Loading profile...', style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      )
          : SingleChildScrollView(
        padding: EdgeInsets.all(isTablet ? 24 : 20),
        child: Column(
          children: [
            // Profile Image
            _buildProfileImage(),

            SizedBox(height: 20),

            // Contact Info (Read-only)
            if (widget.currentEmail != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.email, color: Colors.blue.shade600, size: 20),
                    SizedBox(width: 12),
                    Text(
                      "${loc.email}: ${widget.currentEmail}",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

            SizedBox(height: 12),

            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.phone, color: Colors.green.shade600, size: 20),
                  SizedBox(width: 12),
                  Text(
                    "${loc.phone}: ${widget.currentPhone}",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            Divider(height: 40, thickness: 1, color: Colors.grey.shade300),

            // Editable Fields
            _buildTextField(
              loc.name,
              _nameController,
              Icons.person,
              isRequired: true,
            ),

            _buildDateField(loc.birthdate, _birthdateController),

            _buildGenderDropdown(loc),

            _buildRegionDropdown(loc),

            SizedBox(height: 40),

            // Save Button with Animation
            AnimatedBuilder(
              animation: _saveAnimationController,
              builder: (context, child) {
                return Container(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF7EC7DD),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _isSaving
                        ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Saving...', style: TextStyle(fontSize: 16)),
                      ],
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.save, size: 20),
                        SizedBox(width: 8),
                        Text(loc.saveChanges, style: TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                );
              },
            ),

            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon,
      {bool isRequired = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.grey.shade600),
              SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
              if (isRequired)
                Text(' *', style: TextStyle(color: Colors.red, fontSize: 16)),
            ],
          ),
          SizedBox(height: 8),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Color(0xFF7EC7DD), width: 2),
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(String label, TextEditingController controller) {
    return Padding(
      padding: EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today, size: 20, color: Colors.grey.shade600),
              SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          GestureDetector(
            onTap: _selectBirthdate,
            child: AbsorbPointer(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'DD-MM-YYYY',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xFF7EC7DD), width: 2),
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  suffixIcon: Icon(Icons.date_range, color: Color(0xFF7EC7DD)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderDropdown(AppLocalizations loc) {
    const genders = ['Male', 'Female', 'Other'];

    return Padding(
      padding: EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person_outline, size: 20, color: Colors.grey.shade600),
              SizedBox(width: 8),
              Text(
                loc.gender,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButton<String>(
              value: _selectedGender,
              isExpanded: true,
              underline: SizedBox(),
              icon: Icon(Icons.arrow_drop_down, color: Color(0xFF7EC7DD)),
              items: genders.map((gender) => DropdownMenuItem(
                value: gender,
                child: Text(gender),
              )).toList(),
              onChanged: (value) => setState(() => _selectedGender = value!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegionDropdown(AppLocalizations loc) {
    const regions = [
      'Punjab/India',
      'Delhi/India',
      'Mumbai/India',
      'Bangalore/India',
      'Chennai/India',
      'Hyderabad/India',
      'Kolkata/India',
      'Ahmedabad/India',
      'Pune/India',
      'Jaipur/India',
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on, size: 20, color: Colors.grey.shade600),
              SizedBox(width: 8),
              Text(
                loc.stateRegion,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButton<String>(
              value: _selectedRegion,
              isExpanded: true,
              underline: SizedBox(),
              icon: Icon(Icons.arrow_drop_down, color: Color(0xFF7EC7DD)),
              items: regions.map((region) => DropdownMenuItem(
                value: region,
                child: Text(region),
              )).toList(),
              onChanged: (value) => setState(() => _selectedRegion = value!),
            ),
          ),
        ],
      ),
    );
  }
}