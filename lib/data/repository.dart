import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models/app_notification.dart';
import 'models/integration.dart';
import 'models/lead.dart';
import 'models/media.dart';
import 'models/platform.dart';
import 'models/upload.dart';

/// Local persistence (JSON in SharedPreferences). Swap this class for an API
/// client later — the rest of the app only talks to [AppState].
class Repository {
  Repository(this._prefs);

  static const _kVersion = 'etor.schema';
  static const _schema = 1;
  static const _kUploads = 'etor.uploads';
  static const _kLeads = 'etor.leads';
  static const _kNotifications = 'etor.notifications';
  static const _kAccounts = 'etor.accounts';
  static const _kProfile = 'etor.profile';
  static const _kRecents = 'etor.recentMedia';
  static const _kSimulate = 'etor.simulateLeads';

  final SharedPreferences _prefs;

  static Future<Repository> open() async => Repository(await SharedPreferences.getInstance());

  bool get hasData => _prefs.getInt(_kVersion) == _schema && _prefs.containsKey(_kUploads);

  List<T> _list<T>(String key, T Function(Map<String, dynamic>) parse) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => parse((e as Map).cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return [];
    }
  }

  List<Upload> loadUploads() => _list(_kUploads, Upload.fromJson);
  List<Lead> loadLeads() => _list(_kLeads, Lead.fromJson);
  List<AppNotification> loadNotifications() => _list(_kNotifications, AppNotification.fromJson);
  List<SocialAccount> loadAccounts() => _list(_kAccounts, SocialAccount.fromJson);
  List<MediaRef> loadRecents() => _list(_kRecents, MediaRef.fromJson);

  UserProfile? loadProfile() {
    final raw = _prefs.getString(_kProfile);
    if (raw == null) return null;
    return UserProfile.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
  }

  bool loadSimulate() => _prefs.getBool(_kSimulate) ?? true;

  /// Kept outside [clear] so resetting demo data doesn't replay the welcome tour.
  static const _kOnboarded = 'etor.onboarded';
  bool loadOnboarded() => _prefs.getBool(_kOnboarded) ?? false;
  Future<void> saveOnboarded(bool v) => _prefs.setBool(_kOnboarded, v);

  // Company integrations (masked hints only — never raw secrets) + role.
  // Kept outside [clear] so resetting demo data never wipes company setup.
  static const _kIntegrations = 'etor.integrations';
  static const _kIsAdmin = 'etor.isAdmin';

  IntegrationConfig? loadIntegrations() {
    final raw = _prefs.getString(_kIntegrations);
    if (raw == null) return null;
    try {
      return IntegrationConfig.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  Future<void> saveIntegrations(IntegrationConfig c) => _prefs.setString(_kIntegrations, jsonEncode(c.toJson()));
  bool loadIsAdmin() => _prefs.getBool(_kIsAdmin) ?? true;
  Future<void> saveIsAdmin(bool v) => _prefs.setBool(_kIsAdmin, v);

  static const _kUploadTips = 'etor.showUploadTips';
  bool loadShowUploadTips() => _prefs.getBool(_kUploadTips) ?? true;
  Future<void> saveShowUploadTips(bool v) => _prefs.setBool(_kUploadTips, v);

  Future<void> saveUploads(List<Upload> v) =>
      _prefs.setString(_kUploads, jsonEncode(v.map((e) => e.toJson()).toList()));
  Future<void> saveLeads(List<Lead> v) =>
      _prefs.setString(_kLeads, jsonEncode(v.map((e) => e.toJson()).toList()));
  Future<void> saveNotifications(List<AppNotification> v) =>
      _prefs.setString(_kNotifications, jsonEncode(v.map((e) => e.toJson()).toList()));
  Future<void> saveAccounts(List<SocialAccount> v) =>
      _prefs.setString(_kAccounts, jsonEncode(v.map((e) => e.toJson()).toList()));
  Future<void> saveRecents(List<MediaRef> v) =>
      _prefs.setString(_kRecents, jsonEncode(v.map((e) => e.toJson()).toList()));
  Future<void> saveProfile(UserProfile p) => _prefs.setString(_kProfile, jsonEncode(p.toJson()));
  Future<void> saveSimulate(bool v) => _prefs.setBool(_kSimulate, v);
  Future<void> markSchema() => _prefs.setInt(_kVersion, _schema);

  Future<void> clear() async {
    for (final k in [_kVersion, _kUploads, _kLeads, _kNotifications, _kAccounts, _kProfile, _kRecents, _kSimulate]) {
      await _prefs.remove(k);
    }
  }
}
