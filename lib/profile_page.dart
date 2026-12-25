import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io';
import 'services/profile_service.dart';

class ProfilePage extends StatefulWidget {
  final String userId;
  final String userEmail;

  const ProfilePage({
    super.key,
    required this.userId,
    required this.userEmail,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileService _profileService = ProfileService();
  final ImagePicker _imagePicker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _contactController;
  late TextEditingController _emergencyNameController;
  late TextEditingController _emergencyPhoneController;
  late TextEditingController _emergencyEmailController;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _profileImage; // Base64
  File? _selectedImageFile; // For preview
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _contactController = TextEditingController();
    _emergencyNameController = TextEditingController();
    _emergencyPhoneController = TextEditingController();
    _emergencyEmailController = TextEditingController();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _profileService.getUserProfile(widget.userId);
      final prefs = await SharedPreferences.getInstance();

      if (profile != null) {
        setState(() {
          _nameController.text = profile.name;
          _contactController.text = profile.contactNumber;
          _profileImage = profile.profileImageBase64;
          // Load emergency contact
          _emergencyNameController.text = prefs.getString('profile_${widget.userId}_emergency_name') ?? '';
          _emergencyPhoneController.text = prefs.getString('profile_${widget.userId}_emergency_phone') ?? '';
          _emergencyEmailController.text = prefs.getString('profile_${widget.userId}_emergency_email') ?? '';
          _isLoading = false;
        });
      } else {
        // No profile yet, create empty one
        setState(() {
          _nameController.text = '';
          _contactController.text = '';
          _emergencyNameController.text = '';
          _emergencyPhoneController.text = '';
          _emergencyEmailController.text = '';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading profile: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        final bytes = await File(pickedFile.path).readAsBytes();
        final base64String = base64Encode(bytes);

        setState(() {
          _profileImage = base64String;
          _selectedImageFile = File(pickedFile.path);
          _successMessage = '✅ Image selected';
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error picking image: $e';
      });
    }
  }

  Future<void> _removeImage() async {
    setState(() {
      _profileImage = null;
      _selectedImageFile = null;
      _successMessage = '✅ Image removed';
    });
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Name cannot be empty';
      });
      return;
    }

    if (_contactController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Contact number cannot be empty';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final profile = UserProfile(
        userId: widget.userId,
        name: _nameController.text.trim(),
        email: widget.userEmail,
        contactNumber: _contactController.text.trim(),
        profileImageBase64: _profileImage,
        createdDate: DateTime.now(),
        lastUpdated: DateTime.now(),
      );

      final saved = await _profileService.saveUserProfile(profile);

      if (saved) {
        // Save emergency contact to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('profile_${widget.userId}_emergency_name', _emergencyNameController.text.trim());
        await prefs.setString('profile_${widget.userId}_emergency_phone', _emergencyPhoneController.text.trim());
        await prefs.setString('profile_${widget.userId}_emergency_email', _emergencyEmailController.text.trim());

        setState(() {
          _successMessage = '✅ Profile & Emergency Contact updated successfully!';
          _isSaving = false;
        });

        // Show success and go back
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Profile updated successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) Navigator.pop(context);
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to save profile';
          _isSaving = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error saving profile: $e';
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: const Color(0xFF1A1F3A),
        elevation: 0,
      ),
      backgroundColor: const Color(0xFF0A0E27),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            )
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profile Image Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1F3A),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.blue.shade400.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Profile Image
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.blue.shade900.withValues(alpha: 0.5),
                              border: Border.all(
                                color: Colors.blue.shade400,
                                width: 3,
                              ),
                            ),
                            child: _profileImage != null || _selectedImageFile != null
                                ? ClipOval(
                                    child: _selectedImageFile != null
                                        ? Image.file(
                                            _selectedImageFile!,
                                            fit: BoxFit.cover,
                                          )
                                        : Image.memory(
                                            base64Decode(_profileImage!),
                                            fit: BoxFit.cover,
                                          ),
                                  )
                                : Center(
                                    child: Icon(
                                      Icons.person,
                                      size: 60,
                                      color: Colors.blue.shade400,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 16),
                          // Image Buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _pickImage,
                                icon: const Icon(Icons.photo_library),
                                label: const Text('Change Photo'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue.shade600,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                              if (_profileImage != null) ...[
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                  onPressed: _removeImage,
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Remove'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade600,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Email Display (Read-only)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF252D47),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey.shade700,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Email Address',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.email_outlined,
                                color: Colors.blue.shade400,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.userEmail,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Name Field
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        labelStyle: TextStyle(color: Colors.grey.shade400),
                        prefixIcon: Icon(
                          Icons.person_outline,
                          color: Colors.blue.shade400,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade700),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.blue.shade400,
                            width: 2,
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF252D47),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Contact Number Field
                    TextField(
                      controller: _contactController,
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Contact Number',
                        labelStyle: TextStyle(color: Colors.grey.shade400),
                        prefixIcon: Icon(
                          Icons.phone_outlined,
                          color: Colors.blue.shade400,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade700),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.blue.shade400,
                            width: 2,
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF252D47),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 🚨 Emergency Contact Section
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.red.shade900.withValues(alpha: 0.15),
                        border: Border.all(color: Colors.red.shade400, width: 1.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.emergency, color: Colors.red.shade400, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Emergency Contact',
                                style: TextStyle(
                                  color: Colors.red.shade300,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'This contact will be notified if you have a Red Alert (Emergency)',
                            style: TextStyle(color: Colors.red.shade200, fontSize: 11),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Emergency Contact Name
                    TextField(
                      controller: _emergencyNameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Emergency Contact Name',
                        labelStyle: TextStyle(color: Colors.grey.shade400),
                        prefixIcon: Icon(Icons.person_outline, color: Colors.red.shade400),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade700),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.red.shade400, width: 2),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF252D47),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Emergency Contact Phone
                    TextField(
                      controller: _emergencyPhoneController,
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Emergency Contact Phone (for SMS)',
                        labelStyle: TextStyle(color: Colors.grey.shade400),
                        prefixIcon: Icon(Icons.phone, color: Colors.red.shade400),
                        hintText: '+1 (555) 123-4567',
                        hintStyle: TextStyle(color: Colors.grey.shade600),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade700),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.red.shade400, width: 2),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF252D47),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Emergency Contact Email
                    TextField(
                      controller: _emergencyEmailController,
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Emergency Contact Email',
                        labelStyle: TextStyle(color: Colors.grey.shade400),
                        prefixIcon: Icon(Icons.email_outlined, color: Colors.red.shade400),
                        hintText: 'emergency@example.com',
                        hintStyle: TextStyle(color: Colors.grey.shade600),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade700),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.red.shade400, width: 2),
                        ),
                        filled: true,
                        fillColor: const Color(0xFF252D47),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Error Message
                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade900.withValues(alpha: 0.3),
                          border: Border.all(color: Colors.red.shade400),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red.shade400),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: Colors.red.shade400,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Success Message
                    if (_successMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.shade900.withValues(alpha: 0.3),
                          border: Border.all(color: Colors.green.shade400),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_outline,
                                color: Colors.green.shade400),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _successMessage!,
                                style: TextStyle(
                                  color: Colors.green.shade400,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (_errorMessage != null || _successMessage != null)
                      const SizedBox(height: 16),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade600,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text(
                                'Save Profile',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _emergencyEmailController.dispose();
    super.dispose();
  }
}
