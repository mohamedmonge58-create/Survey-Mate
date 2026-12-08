import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/user_entity.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String _keyIsLoggedIn = 'survey_mate_is_logged_in';
  static const String _keyIsGuestMode = 'survey_mate_is_guest_mode';
  static const String _keyUserEmail = 'survey_mate_user_email';
  static const String _keyUserName = 'survey_mate_user_name';

  UserEntity? _currentUser;
  UserEntity? get currentUser => _currentUser;

  bool _isGuest = false;
  bool get isLoggedIn => _currentUser != null && !_isGuest;
  bool get isGuestMode => _currentUser != null && _isGuest;

  bool get hasValidSession => _currentUser != null;

  /// Restores session state from persistent disk storage (SharedPreferences)
  Future<bool> checkSessionValidity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload(); // Force fresh read from physical disk

      final bool storedLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
      final bool storedGuestMode = prefs.getBool(_keyIsGuestMode) ?? false;
      final String? storedEmail = prefs.getString(_keyUserEmail);
      final String? storedName = prefs.getString(_keyUserName);

      debugPrint(
          '[SESSION_DEBUG] Guest mode read at startup: $storedGuestMode');
      debugPrint('[SESSION_DEBUG] LoggedIn read at startup: $storedLoggedIn');
      debugPrint('[SESSION_DEBUG] Stored Email: $storedEmail');

      if (storedLoggedIn && storedEmail != null && storedEmail.isNotEmpty) {
        _currentUser = UserEntity(
          id: 'user_${storedEmail.hashCode}',
          name: storedName ?? 'مسّاح محترف',
          email: storedEmail,
        );
        _isGuest = false;
        debugPrint(
            '[SESSION_DEBUG] Startup decision: Registered User ($storedEmail)');
        return true;
      }

      if (storedGuestMode) {
        _currentUser = UserEntity(
          id: 'guest_user',
          name: storedName ?? 'مسّاح محترف (زائر)',
          email: storedEmail ?? 'guest@surveymate.com',
        );
        _isGuest = true;
        debugPrint('[SESSION_DEBUG] Startup decision: Offline Guest Mode');
        return true;
      }

      _currentUser = null;
      _isGuest = false;
      debugPrint('[SESSION_DEBUG] Startup decision: No valid session found');
      return false;
    } catch (e) {
      debugPrint('[SESSION_DEBUG] Error reading session from disk: $e');
      _currentUser = null;
      _isGuest = false;
      return false;
    }
  }

  /// Enables Offline Field Guest Mode and persists to disk
  Future<void> setGuestUser([String email = 'guest@surveymate.com']) async {
    _currentUser = UserEntity(
      id: 'guest_user',
      name: 'مسّاح محترف (زائر)',
      email: email,
    );
    _isGuest = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, false);
      await prefs.setBool(_keyIsGuestMode, true);
      await prefs.setString(_keyUserEmail, email);
      await prefs.setString(_keyUserName, 'مسّاح محترف (زائر)');

      // Verify read-back from SharedPreferences
      await prefs.reload();
      final verifiedGuest = prefs.getBool(_keyIsGuestMode) ?? false;
      debugPrint('[SESSION_DEBUG] Guest mode saved: $verifiedGuest');
      debugPrint(
          '[SESSION_DEBUG] Guest email saved: ${prefs.getString(_keyUserEmail)}');
    } catch (e) {
      debugPrint('[SESSION_DEBUG] Error persisting guest mode to disk: $e');
    }
  }

  /// Performs user login and persists session to disk
  Future<UserEntity> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (password.length < 6) {
      throw Exception('كلمة المرور يجب أن لا تقل عن 6 أحرف.');
    }

    final nameFromEmail = email.split('@').first;
    final formattedName = nameFromEmail.isNotEmpty
        ? nameFromEmail[0].toUpperCase() + nameFromEmail.substring(1)
        : 'مسّاح محترف';

    _currentUser = UserEntity(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: formattedName,
      email: email.trim(),
    );
    _isGuest = false;

    if (rememberMe) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_keyIsLoggedIn, true);
        await prefs.setBool(_keyIsGuestMode, false);
        await prefs.setString(_keyUserEmail, email.trim());
        await prefs.setString(_keyUserName, formattedName);

        // Verify read-back from SharedPreferences
        await prefs.reload();
        final verifiedLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
        debugPrint(
            '[SESSION_DEBUG] Registered user session saved: $verifiedLoggedIn');
      } catch (e) {
        debugPrint('[SESSION_DEBUG] Error persisting user session: $e');
      }
    }

    return _currentUser!;
  }

  /// Performs user registration and persists session to disk
  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (password.length < 6) {
      throw Exception('كلمة المرور يجب أن لا تقل عن 6 أحرف.');
    }

    _currentUser = UserEntity(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim(),
      email: email.trim(),
    );
    _isGuest = false;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, true);
      await prefs.setBool(_keyIsGuestMode, false);
      await prefs.setString(_keyUserEmail, email.trim());
      await prefs.setString(_keyUserName, name.trim());

      // Verify read-back from SharedPreferences
      await prefs.reload();
      final verifiedLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
      debugPrint(
          '[SESSION_DEBUG] Registration session saved: $verifiedLoggedIn');
    } catch (e) {
      debugPrint('[SESSION_DEBUG] Error persisting registration session: $e');
    }

    return _currentUser!;
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (!email.contains('@') || !email.contains('.')) {
      throw Exception('الرجاء أدخل عنوان بريد إلكتروني صحيح.');
    }
  }

  /// Clears session and removes keys from disk upon explicit logout
  Future<void> logout() async {
    debugPrint(
        '[SESSION_DEBUG] Logout initiated: Clearing disk storage keys...');
    _currentUser = null;
    _isGuest = false;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyIsLoggedIn);
      await prefs.remove(_keyIsGuestMode);
      await prefs.remove(_keyUserEmail);
      await prefs.remove(_keyUserName);

      await prefs.reload();
      debugPrint(
          '[SESSION_DEBUG] Storage cleared -> IsLoggedIn: ${prefs.getBool(_keyIsLoggedIn)}, IsGuestMode: ${prefs.getBool(_keyIsGuestMode)}');
    } catch (e) {
      debugPrint('[SESSION_DEBUG] Error clearing disk storage on logout: $e');
    }
  }
}
