import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class UserProfile {
  final String userId;
  final String name;
  final String email;
  final String contactNumber;
  final String? profileImageBase64; // Store image as base64
  final String? emergencyContactName;
  final String? emergencyContactNumber;
  final String? emergencyContactEmail;
  final double personalBestPeakFlow; // User's baseline peak flow in L/min
  final DateTime createdDate;
  final DateTime lastUpdated;

  UserProfile({
    required this.userId,
    required this.name,
    required this.email,
    required this.contactNumber,
    this.profileImageBase64,
    this.emergencyContactName,
    this.emergencyContactNumber,
    this.emergencyContactEmail,
    this.personalBestPeakFlow = 400.0, // Default baseline
    required this.createdDate,
    required this.lastUpdated,
  });

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'email': email,
      'contactNumber': contactNumber,
      'profileImageBase64': profileImageBase64,
      'emergencyContactName': emergencyContactName,
      'emergencyContactNumber': emergencyContactNumber,
      'emergencyContactEmail': emergencyContactEmail,
      'personalBestPeakFlow': personalBestPeakFlow,
      'createdDate': createdDate.toIso8601String(),
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  // Create from JSON
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['userId'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      contactNumber: json['contactNumber'] as String,
      profileImageBase64: json['profileImageBase64'] as String?,
      emergencyContactName: json['emergencyContactName'] as String?,
      emergencyContactNumber: json['emergencyContactNumber'] as String?,
      emergencyContactEmail: json['emergencyContactEmail'] as String?,
      personalBestPeakFlow: (json['personalBestPeakFlow'] as num?)?.toDouble() ?? 400.0,
      createdDate: DateTime.parse(json['createdDate'] as String),
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
    );
  }

  // Create copy with updates
  UserProfile copyWith({
    String? name,
    String? contactNumber,
    String? profileImageBase64,
  }) {
    return UserProfile(
      userId: userId,
      name: name ?? this.name,
      email: email,
      contactNumber: contactNumber ?? this.contactNumber,
      profileImageBase64: profileImageBase64 ?? this.profileImageBase64,
      createdDate: createdDate,
      lastUpdated: DateTime.now(),
    );
  }
}

class ProfileService {
  static final ProfileService _instance = ProfileService._internal();

  factory ProfileService() {
    return _instance;
  }

  ProfileService._internal();

  static const String _profilePrefix = 'profile_';

  /// Get user profile
  Future<UserProfile?> getUserProfile(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileJson = prefs.getString('$_profilePrefix$userId');

      if (profileJson == null) return null;

      final decoded = jsonDecode(profileJson) as Map<String, dynamic>;
      return UserProfile.fromJson(decoded);
    } catch (e) {
      print('❌ Error getting profile: $e');
      return null;
    }
  }

  /// Create or update user profile
  Future<bool> saveUserProfile(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = jsonEncode(profile.toJson());
      await prefs.setString('$_profilePrefix${profile.userId}', json);
      print('✅ Profile saved for ${profile.userId}');
      return true;
    } catch (e) {
      print('❌ Error saving profile: $e');
      return false;
    }
  }

  /// Update profile name
  Future<bool> updateName(String userId, String newName) async {
    try {
      final profile = await getUserProfile(userId);
      if (profile == null) return false;

      final updated = profile.copyWith(name: newName);
      return await saveUserProfile(updated);
    } catch (e) {
      print('❌ Error updating name: $e');
      return false;
    }
  }

  /// Update contact number
  Future<bool> updateContactNumber(String userId, String newContactNumber) async {
    try {
      final profile = await getUserProfile(userId);
      if (profile == null) return false;

      final updated = profile.copyWith(contactNumber: newContactNumber);
      return await saveUserProfile(updated);
    } catch (e) {
      print('❌ Error updating contact: $e');
      return false;
    }
  }

  /// Update profile image (as base64)
  Future<bool> updateProfileImage(String userId, String? imageBase64) async {
    try {
      final profile = await getUserProfile(userId);
      if (profile == null) return false;

      final updated = profile.copyWith(profileImageBase64: imageBase64);
      return await saveUserProfile(updated);
    } catch (e) {
      print('❌ Error updating image: $e');
      return false;
    }
  }

  /// Delete profile
  Future<bool> deleteProfile(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_profilePrefix$userId');
      print('✅ Profile deleted for $userId');
      return true;
    } catch (e) {
      print('❌ Error deleting profile: $e');
      return false;
    }
  }

  /// Check if profile exists
  Future<bool> profileExists(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey('$_profilePrefix$userId');
    } catch (e) {
      return false;
    }
  }
}
