import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme_state.dart';

class SavedAccount {
  final String userId;
  final String email;
  final String fullName;
  final String avatarUrl;
  final String refreshToken;
  final String password;

  SavedAccount({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.avatarUrl,
    required this.refreshToken,
    this.password = '',
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'fullName': fullName,
        'avatarUrl': avatarUrl,
        'refreshToken': refreshToken,
        'password': password,
      };

  factory SavedAccount.fromJson(Map<String, dynamic> j) => SavedAccount(
        userId: j['userId']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        fullName: j['fullName']?.toString() ?? '',
        avatarUrl: j['avatarUrl']?.toString() ?? '',
        refreshToken: j['refreshToken']?.toString() ?? '',
        password: j['password']?.toString() ?? '',
      );
}

class AuthStore extends ChangeNotifier {
  AuthStore(this.theme);

  final ThemeState theme;
  final SupabaseClient sb = Supabase.instance.client;

  Session? session;
  Map<String, dynamic>? profile;
  List<SavedAccount> savedAccounts = [];
  bool loading = true;
  StreamSubscription? _sub;

  static const _topPlanEmails = {
    'mohammed.shams911@outlook.com',
    'mohammedshams594@gmail.com',
  };

  User? get user => session?.user;
  String get planTier {
    final email = (user?.email ?? '').trim().toLowerCase();
    if (_topPlanEmails.contains(email)) {
      return 'business_plus';
    }
    final t = profile?['subscription_tier']?.toString().trim().toLowerCase() ?? '';
    return t.isEmpty ? 'free' : t;
  }

  bool get isPro => planTier != 'free';
  String get planLabel => switch (planTier) {
        'business_plus' => 'Business Plus',
        'business' => 'Business',
        'pro' => 'Pro',
        _ => 'Free',
      };
  String get displayName {
    final n = profile?['full_name']?.toString() ?? user?.userMetadata?['full_name']?.toString() ?? '';
    return n.trim().isEmpty ? (user?.email?.split('@').first ?? 'there') : n;
  }

  Future<void> init() async {
    await _loadSavedAccounts();
    session = sb.auth.currentSession;
    if (user != null) {
      await _fetchProfile();
      await _rememberActiveAccount();
    }
    loading = false;
    notifyListeners();
    _sub = sb.auth.onAuthStateChange.listen((data) async {
      final prevId = user?.id;
      session = data.session;
      if (user == null) {
        profile = null;
      } else if (user!.id != prevId || profile == null) {
        await _fetchProfile();
      }
      if (session != null && user != null) {
        await _rememberActiveAccount();
      }
      notifyListeners();
    });
  }

  Future<void> _loadSavedAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('taskora_saved_accounts');
      if (raw == null || raw.isEmpty) return;
      final list = jsonDecode(raw) as List;
      savedAccounts = list.whereType<Map>().map((e) => SavedAccount.fromJson(Map<String, dynamic>.from(e))).where((a) => a.userId.isNotEmpty).toList();
    } catch (_) {}
  }

  Future<void> _persistSavedAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('taskora_saved_accounts', jsonEncode(savedAccounts.map((a) => a.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> _rememberActiveAccount({String? password}) async {
    final s = session;
    final u = user;
    if (s == null || u == null) return;
    final rt = s.refreshToken ?? '';
    final existing = savedAccounts.where((a) => a.userId == u.id).firstOrNull;
    final pw = (password != null && password.isNotEmpty) ? password : (existing?.password ?? '');
    if (rt.isEmpty && pw.isEmpty) return;
    final entry = SavedAccount(
      userId: u.id,
      email: u.email ?? '',
      fullName: displayName,
      avatarUrl: profile?['avatar_url']?.toString() ?? '',
      refreshToken: rt.isNotEmpty ? rt : (existing?.refreshToken ?? ''),
      password: pw,
    );
    savedAccounts.removeWhere((a) => a.userId == u.id);
    savedAccounts.insert(0, entry);
    await _persistSavedAccounts();
  }

  Future<String?> switchAccount(SavedAccount acc) async {
    if (acc.userId == user?.id) return null;
    await _rememberActiveAccount();
    if (acc.refreshToken.isNotEmpty) {
      try {
        final res = await sb.auth.setSession(acc.refreshToken);
        session = res.session;
        if (session != null) {
          await _fetchProfile();
          await _rememberActiveAccount();
          notifyListeners();
          return null;
        }
      } catch (_) {}
    }
    if (acc.password.isNotEmpty && acc.email.isNotEmpty) {
      try {
        final res = await sb.auth.signInWithPassword(email: acc.email, password: acc.password);
        session = res.session;
        if (session != null) {
          await _fetchProfile();
          await _rememberActiveAccount(password: acc.password);
          notifyListeners();
          return null;
        }
      } catch (_) {}
    }
    return 'Session expired for ${acc.email}. Please sign in again.';
  }

  Future<void> removeSavedAccount(String targetUid) async {
    savedAccounts.removeWhere((a) => a.userId == targetUid);
    await _persistSavedAccounts();
    if (user?.id == targetUid) {
      if (savedAccounts.isNotEmpty) {
        final err = await switchAccount(savedAccounts.first);
        if (err != null) await signOut();
      } else {
        await signOut();
      }
    } else {
      notifyListeners();
    }
  }

  Future<void> signOutKeepSaved() async {
    await _rememberActiveAccount();
    try {
      await sb.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    profile = null;
    session = null;
    notifyListeners();
  }

  Future<void> _fetchProfile() async {
    final uid = user?.id;
    if (uid == null) return;
    try {
      profile = await sb.from('profiles').select().eq('id', uid).maybeSingle();
    } catch (e) {
      debugPrint('profile fetch failed: $e');
    }
    await theme.loadUser(uid);
  }

  Future<void> refreshProfile() async {
    await _fetchProfile();
    notifyListeners();
  }

  String _friendlyErr(Object e) {
    final s = e.toString();
    if (s.contains('SocketException') || s.contains('Failed host lookup')) {
      return 'Unable to reach server. Please check your internet connection and try again.';
    }
    return s;
  }

  Future<String?> signIn(String email, String password) async {
    try {
      final res = await sb.auth.signInWithPassword(email: email.trim(), password: password);
      session = res.session;
      if (session != null) {
        await _fetchProfile();
        await _rememberActiveAccount(password: password);
        notifyListeners();
      }
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return _friendlyErr(e);
    }
  }

  Future<String?> signInWithOAuth(OAuthProvider provider) async {
    try {
      await sb.auth.signInWithOAuth(
        provider,
        redirectTo: 'taskora://login-callback',
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return _friendlyErr(e);
    }
  }

  /// Returns (error, needsVerification).
  Future<(String?, bool)> signUp(String fullName, String email, String password) async {
    try {
      final res = await sb.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
        emailRedirectTo: 'taskora://login-callback',
      );
      return (null, res.session == null);
    } on AuthException catch (e) {
      return (e.message, false);
    } catch (e) {
      return (_friendlyErr(e), false);
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await sb.auth.resetPasswordForEmail(email.trim(), redirectTo: 'taskora://login-callback');
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updatePassword(String pw) async {
    try {
      await sb.auth.updateUser(UserAttributes(password: pw));
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateProfile(Map<String, dynamic> patch) async {
    final uid = user?.id;
    if (uid == null) return 'Not authenticated';
    try {
      profile = await sb.from('profiles').update(patch).eq('id', uid).select().single();
      await _rememberActiveAccount();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await _rememberActiveAccount();
    try {
      await sb.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    profile = null;
    session = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
