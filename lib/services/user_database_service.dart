class UserDatabaseService {
  static final UserDatabaseService _instance = UserDatabaseService._internal();

  factory UserDatabaseService() {
    return _instance;
  }

  UserDatabaseService._internal();

  // Mock user database
  final Map<String, Map<String, dynamic>> _users = {
    'admin@example.com': {
      'email': 'admin@example.com',
      'password': 'admin123', // In production: hashed
      'full_name': 'Admin User',
      'created_at': '2025-01-01',
      'verified': true,
    },
    'demo@example.com': {
      'email': 'demo@example.com',
      'password': 'demo123',
      'full_name': 'Demo User',
      'created_at': '2025-01-02',
      'verified': true,
    },
  };

  /// Register new user
  Future<Map<String, dynamic>> registerUser({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      // Check if user already exists
      if (_users.containsKey(email)) {
        return {
          'success': false,
          'message':
              'Email already registered. Please use another email or login.',
        };
      }

      // Validate inputs
      if (email.isEmpty || !email.contains('@')) {
        return {
          'success': false,
          'message': 'Please enter a valid email address.',
        };
      }

      if (password.isEmpty || password.length < 6) {
        return {
          'success': false,
          'message': 'Password must be at least 6 characters long.',
        };
      }

      if (fullName.isEmpty) {
        return {
          'success': false,
          'message': 'Please enter your full name.',
        };
      }

      // Add user to mock database (not yet verified)
      _users[email] = {
        'email': email,
        'password': password, // In production: use bcrypt or similar
        'full_name': fullName,
        'created_at': DateTime.now().toIso8601String(),
        'verified': false,
      };

      return {
        'success': true,
        'message': 'Registration successful! Please verify your email.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Registration failed: $e',
      };
    }
  }

  /// Login user
  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      // Check if user exists
      if (!_users.containsKey(email)) {
        return {
          'success': false,
          'message': 'User not found. Please register first.',
        };
      }

      final user = _users[email]!;

      // Check if email is verified
      if (!(user['verified'] ?? false)) {
        return {
          'success': false,
          'message':
              'Email not verified. Please check your email for verification link.',
          'requires_verification': true,
        };
      }

      // Check password
      if (user['password'] != password) {
        return {
          'success': false,
          'message': 'Invalid password. Please try again.',
        };
      }

      // Login successful
      return {
        'success': true,
        'message': 'Login successful!',
        'user': {
          'email': user['email'],
          'full_name': user['full_name'],
        },
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Login failed: $e',
      };
    }
  }

  /// Mark email as verified
  Future<bool> markEmailVerified(String email) async {
    try {
      if (_users.containsKey(email)) {
        _users[email]!['verified'] = true;
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Failed to mark email verified: $e');
      return false;
    }
  }

  /// Get user by email
  Map<String, dynamic>? getUser(String email) {
    return _users[email];
  }

  /// Check if user exists
  bool userExists(String email) {
    return _users.containsKey(email);
  }

  /// Check if email is verified
  bool isEmailVerified(String email) {
    final user = _users[email];
    return user != null && (user['verified'] ?? false);
  }

  /// Get all users (for debugging only)
  Map<String, Map<String, dynamic>> getAllUsers() {
    return _users;
  }
}
