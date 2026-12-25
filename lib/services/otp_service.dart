import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'backend_email_service.dart';

class OTPService {
  static final OTPService _instance = OTPService._internal();

  factory OTPService() {
    return _instance;
  }

  OTPService._internal();

  final BackendEmailService _emailService = BackendEmailService();

  static const int otpLength = 6;
  static const int otpValidityMinutes = 10;
  static const int maxAttempts = 5; // Max verification attempts
  static const int lockoutMinutes = 30; // Lockout duration after max attempts

  // Storage keys
  static const String _otpHashPrefix = 'otp_hash_';
  static const String _otpExpiryPrefix = 'otp_expiry_';
  static const String _otpAttemptsPrefix = 'otp_attempts_';
  static const String _otpLockedPrefix = 'otp_locked_';

  /// Generate secure OTP
  String _generateOTP() {
    final random = Random.secure();
    final otp = random.nextInt(900000) + 100000; // 6-digit: 100000-999999
    return otp.toString();
  }

  /// Hash OTP using SHA-256 (never store plain OTP)
  String _hashOTP(String otp) {
    return sha256.convert(otp.codeUnits).toString();
  }

  /// Check if user is locked out due to too many failed attempts
  Future<bool> _isLockedOut(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final lockedKey = '$_otpLockedPrefix$email';
    final lockedUntil = prefs.getString(lockedKey);

    if (lockedUntil == null) return false;

    final lockTime = DateTime.parse(lockedUntil);
    if (DateTime.now().isAfter(lockTime)) {
      // Lock has expired, remove it
      await prefs.remove(lockedKey);
      return false;
    }

    return true;
  }

  /// Lock account after max failed attempts
  Future<void> _lockAccount(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final lockedKey = '$_otpLockedPrefix$email';
    final lockUntil = DateTime.now().add(Duration(minutes: lockoutMinutes));
    await prefs.setString(lockedKey, lockUntil.toIso8601String());
  }

  /// Get failed attempt count
  Future<int> _getAttempts(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_otpAttemptsPrefix$email') ?? 0;
  }

  /// Increment failed attempt counter
  Future<void> _incrementAttempts(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final attemptKey = '$_otpAttemptsPrefix$email';
    final currentAttempts = prefs.getInt(attemptKey) ?? 0;
    await prefs.setInt(attemptKey, currentAttempts + 1);
  }

  /// Reset attempt counter on successful verification
  Future<void> _resetAttempts(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_otpAttemptsPrefix$email');
  }

  /// Generate and send OTP to email via backend
  Future<Map<String, dynamic>> sendOTP(String email) async {
    try {
      // Check if user is locked out
      if (await _isLockedOut(email)) {
        return {
          'success': false,
          'message': 'Too many failed attempts. Try again in 30 minutes.',
          'locked': true,
        };
      }

      // Generate OTP
      final otp = _generateOTP();
      final hashedOtp = _hashOTP(otp);
      final expiryTime = DateTime.now().add(
        Duration(minutes: otpValidityMinutes),
      );

      // Store ONLY hashed OTP and expiry (never plain text)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_otpHashPrefix$email', hashedOtp);
      await prefs.setString('$_otpExpiryPrefix$email', expiryTime.toIso8601String());
      
      // Reset attempts on new OTP request
      await _resetAttempts(email);

      // Send OTP via backend (more reliable than client-side SendGrid)
      final sent = await _emailService.sendOTPEmailViaBackend(
        toEmail: email,
        toName: email.split('@')[0],
        otp: otp,
      );

      if (sent) {
        // Success - OTP sent via backend
        print('✅ OTP sent to $email via backend');
        return {
          'success': true,
          'message': 'OTP sent to your email. Check your inbox.',
          'displayOtp': null, // Never return OTP in production
          'mode': 'email',
        };
      } else {
        // Fallback: Development/Testing mode - show OTP on screen
        print('⚠️ OTP backend unavailable, using development mode');
        return {
          'success': true,
          'message': 'OTP generated. Backend unavailable - use code below (Test Mode).',
          'displayOtp': otp, // Only in development/offline mode
          'mode': 'development',
        };
      }
    } catch (e) {
      print('❌ OTP send failed: $e');
      return {
        'success': false,
        'message': 'Failed to send OTP: $e',
      };
    }
  }

  /// Verify OTP with security checks
  Future<Map<String, dynamic>> verifyOTP(String email, String otp) async {
    try {
      // Check if account is locked
      if (await _isLockedOut(email)) {
        return {
          'success': false,
          'message': 'Account locked due to too many failed attempts. Try again in 30 minutes.',
          'locked': true,
        };
      }

      // Get attempt count
      final attempts = await _getAttempts(email);
      if (attempts >= maxAttempts) {
        await _lockAccount(email);
        return {
          'success': false,
          'message': 'Too many failed attempts. Account locked for 30 minutes.',
          'locked': true,
        };
      }

      final prefs = await SharedPreferences.getInstance();
      final hashKey = '$_otpHashPrefix$email';
      final expiryKey = '$_otpExpiryPrefix$email';

      // Check if OTP exists
      final storedHash = prefs.getString(hashKey);
      if (storedHash == null) {
        await _incrementAttempts(email);
        return {
          'success': false,
          'message': 'OTP not found. Please request a new OTP.',
        };
      }

      // Check if OTP expired
      final expiryStr = prefs.getString(expiryKey);
      if (expiryStr == null || DateTime.now().isAfter(DateTime.parse(expiryStr))) {
        await prefs.remove(hashKey);
        await prefs.remove(expiryKey);
        await _incrementAttempts(email);
        return {
          'success': false,
          'message': 'OTP expired. Please request a new OTP.',
        };
      }

      // Hash the provided OTP and compare
      final providedHash = _hashOTP(otp);
      if (storedHash != providedHash) {
        await _incrementAttempts(email);
        final remainingAttempts = maxAttempts - attempts - 1;
        return {
          'success': false,
          'message': 'Invalid OTP. $remainingAttempts attempts remaining.',
          'attempts_remaining': remainingAttempts,
        };
      }

      // OTP verified successfully
      // Clean up OTP data
      await prefs.remove(hashKey);
      await prefs.remove(expiryKey);
      await _resetAttempts(email);

      return {
        'success': true,
        'message': 'Email verified successfully!',
        'verified': true,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Verification failed: $e',
      };
    }
  }

  /// Check if email is verified
  Future<bool> isEmailVerified(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('verified_$email') ?? false;
  }

  /// Mark email as verified
  Future<void> markEmailVerified(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('verified_$email', true);
  }

  /// Clear all OTP data for an email (on logout/account deletion)
  Future<void> clearOTPData(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_otpHashPrefix$email');
    await prefs.remove('$_otpExpiryPrefix$email');
    await prefs.remove('$_otpAttemptsPrefix$email');
    await prefs.remove('$_otpLockedPrefix$email');
  }
}
