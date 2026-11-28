import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/supabase_service.dart';

enum AuthStatus { guest, loggedIn }

class AuthNotifier extends Notifier<AuthStatus> {
  static const String keyIsLoggedIn = 'is_user_logged_in';
  static const String keyUserEmail = 'user_email';
  static const String keyUserName = 'user_name';

  String _userEmail = '';
  String _userName = '';

  /// Loaded synchronously before `runApp` so the first frame already knows
  /// whether the user is signed in (and which admin e-mail to trust).
  static AuthStatus initialStatus = AuthStatus.guest;
  static String initialEmail = '';
  static String initialName = '';

  static Future<void> loadInitialSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(keyIsLoggedIn) ?? false;
      final hasSupabaseSession = SupabaseService.currentUser != null;
      initialEmail = prefs.getString(keyUserEmail) ?? '';
      initialName = prefs.getString(keyUserName) ?? '';
      if (isLoggedIn || hasSupabaseSession) {
        initialStatus = AuthStatus.loggedIn;
      } else {
        initialStatus = AuthStatus.guest;
        initialEmail = '';
        initialName = '';
      }
    } catch (_) {
      initialStatus = AuthStatus.guest;
      initialEmail = '';
      initialName = '';
    }
  }

  String get userEmail => _userEmail.isNotEmpty
      ? _userEmail
      : (SupabaseService.currentUser?.email ?? '');

  String get userName {
    if (_userName.isNotEmpty) return _userName;
    final meta = SupabaseService.currentUser?.userMetadata?['full_name'];
    if (meta != null && meta.toString().trim().isNotEmpty) {
      return meta.toString();
    }
    return 'GlowCare Member';
  }

  @override
  AuthStatus build() {
    _userEmail = initialEmail;
    _userName = initialName;
    return initialStatus;
  }

  Future<void> _saveSession(
    bool loggedIn, {
    String email = '',
    String name = '',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyIsLoggedIn, loggedIn);
      if (loggedIn) {
        if (email.isNotEmpty) {
          await prefs.setString(keyUserEmail, email);
          _userEmail = email;
        }
        if (name.isNotEmpty) {
          await prefs.setString(keyUserName, name);
          _userName = name;
        }
      } else {
        // Never leave a stale identity behind: it could unlock role gating.
        await prefs.remove(keyUserEmail);
        await prefs.remove(keyUserName);
        _userEmail = '';
        _userName = '';
      }
    } catch (_) {}
  }

  Future<void> loginAsGuest() async {
    await _saveSession(false);
    state = AuthStatus.guest;
  }

  Future<String?> signInWithEmail(String email, String password) async {
    if (!SupabaseService.isInitialized) {
      return 'Sign-in is unavailable while the account server is offline.';
    }
    final normalized = email.trim().toLowerCase();
    try {
      final res = await SupabaseService.signIn(
        email: normalized,
        password: password,
      );
      if (res?.user != null && res?.session != null) {
        final meta = res?.user?.userMetadata?['full_name'];
        await _saveSession(
          true,
          email: res?.user?.email ?? normalized,
          name: meta?.toString() ?? '',
        );
        state = AuthStatus.loggedIn;
        return null;
      }
      return 'Sign in failed. Check your email and password.';
    } catch (e) {
      return _friendlyAuthError(e);
    }
  }

  Future<String?> signUpWithEmail(
    String email,
    String password, {
    String name = '',
  }) async {
    if (!SupabaseService.isInitialized) {
      return 'Sign-up is unavailable while the account server is offline.';
    }
    final normalized = email.trim().toLowerCase();
    final displayName = name.trim();
    try {
      final res = await SupabaseService.signUp(
        email: normalized,
        password: password,
        name: displayName,
      );
      if (res?.session == null) {
        return 'Check your inbox to confirm your email, then sign in.';
      }
      await _saveSession(
        true,
        email: res?.user?.email ?? normalized,
        name: displayName,
      );
      state = AuthStatus.loggedIn;
      return null;
    } catch (e) {
      return _friendlyAuthError(e);
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    if (!SupabaseService.isInitialized) {
      return 'Password reset is available when the account server is connected.';
    }
    try {
      await SupabaseService.resetPassword(email.trim().toLowerCase());
      return null;
    } catch (e) {
      return _friendlyAuthError(e);
    }
  }

  Future<void> logOut() async {
    await SupabaseService.signOut();
    await _saveSession(false);
    state = AuthStatus.guest;
  }

  String _friendlyAuthError(Object error) {
    final raw = error.toString();
    if (raw.contains('Invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (raw.contains('already registered') ||
        raw.contains('already been registered')) {
      return 'This email is already registered. Try logging in.';
    }
    if (raw.contains('Password should be') || raw.contains('weak_password')) {
      return 'Password must be at least 6 characters.';
    }
    final lower = raw.toLowerCase();
    if (lower.contains('unable to validate email') ||
        (lower.contains('invalid') && lower.contains('email'))) {
      return 'Enter a valid email address.';
    }
    return 'Something went wrong. Please try again.';
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthStatus>(
  AuthNotifier.new,
);
