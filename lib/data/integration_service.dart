import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:math';

import 'models/integration.dart';

class IntegrationException implements Exception {
  IntegrationException(this.message);
  final String message;
  @override
  String toString() => message;
}

class MetaAssets {
  MetaAssets({required this.setupId, required this.adAccounts, required this.pages, required this.instagramAccounts});
  final String setupId;
  final List<RemoteAsset> adAccounts;
  final List<RemoteAsset> pages;
  final List<RemoteAsset> instagramAccounts;
}

class GoogleAssets {
  GoogleAssets({required this.setupId, required this.channels});
  final String setupId;
  final List<RemoteAsset> channels;
}

/// Format checks shared by the UI and the demo service.
abstract final class CredentialRules {
  static String? metaAppId(String v) =>
      RegExp(r'^\d{10,20}$').hasMatch(v.trim()) ? null : 'App ID is a 10–20 digit number';

  static String? metaAppSecret(String v, {bool optional = false}) {
    if (optional && v.trim().isEmpty) return null;
    return RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(v.trim()) ? null : 'App secret is 32 letters/numbers (a–f, 0–9)';
  }

  static String? metaToken(String v, {bool optional = false}) {
    if (optional && v.trim().isEmpty) return null;
    final t = v.trim();
    return t.startsWith('EAA') && t.length >= 60 ? null : 'System user tokens start with "EAA" and are long';
  }

  static String? googleClientId(String v) =>
      v.trim().endsWith('.apps.googleusercontent.com') ? null : 'Ends with .apps.googleusercontent.com';

  static String? googleSecret(String v, {bool optional = false}) {
    if (optional && v.trim().isEmpty) return null;
    return v.trim().length >= 20 ? null : 'Looks too short — paste the full value';
  }

  static String? googleRefreshToken(String v, {bool optional = false}) {
    if (optional && v.trim().isEmpty) return null;
    return v.trim().startsWith('1//') ? null : 'Refresh tokens start with "1//"';
  }

  static String? googleDevToken(String v, {bool optional = false}) {
    if (optional && v.trim().isEmpty) return null;
    return RegExp(r'^[A-Za-z0-9_\-]{20,24}$').hasMatch(v.trim()) ? null : 'Developer token is ~22 characters';
  }

  static String? customerId(String v, {bool optional = false}) {
    if (optional && v.trim().isEmpty) return null;
    return RegExp(r'^\d{10}$').hasMatch(v.replaceAll('-', '').trim()) ? null : 'Format: 123-456-7890';
  }

  static String? httpsUrl(String v, {bool optional = false}) {
    if (optional && v.trim().isEmpty) return null;
    final u = Uri.tryParse(v.trim());
    return u != null && u.scheme == 'https' && u.host.contains('.') ? null : 'Must be a full https:// URL';
  }

  static String randomToken([int len = 32]) {
    const chars = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(len, (_) => chars[r.nextInt(chars.length)]).join();
  }
}

/// Contract between the app and the company backend.
/// See docs/BACKEND_API.md for the matching server endpoints.
abstract class IntegrationService {
  Future<String> testServer();

  Future<MetaAssets> verifyMeta({required String appId, String? appSecret, String? systemUserToken});
  Future<void> connectMeta({
    required String setupId,
    required String adAccountId,
    required String pageId,
    String? instagramId,
    required String verifyToken,
    required String privacyPolicyUrl,
  });
  Future<String> testMeta();
  Future<void> disconnectMeta();

  Future<GoogleAssets> verifyGoogle({
    required String clientId,
    String? clientSecret,
    String? refreshToken,
    String? developerToken,
    required String customerId,
    String? loginCustomerId,
  });
  Future<void> connectGoogle({required String setupId, required String channelId, required String webhookKey});
  Future<String> testGoogle();
  Future<void> disconnectGoogle();
}

/// Simulated backend so the full admin flow works before a server exists.
class DemoIntegrationService implements IntegrationService {
  DemoIntegrationService(this.companyName);
  final String companyName;

  Future<void> _latency() => Future.delayed(const Duration(milliseconds: 1100));

  @override
  Future<String> testServer() async {
    await _latency();
    return 'Demo mode — no server needed. Switch to Live when your backend is ready.';
  }

  @override
  Future<MetaAssets> verifyMeta({required String appId, String? appSecret, String? systemUserToken}) async {
    await _latency();
    final err = CredentialRules.metaAppId(appId) ??
        (appSecret == null ? null : CredentialRules.metaAppSecret(appSecret)) ??
        (systemUserToken == null ? null : CredentialRules.metaToken(systemUserToken));
    if (err != null) throw IntegrationException(err);
    return MetaAssets(
      setupId: 'demo_${CredentialRules.randomToken(8)}',
      adAccounts: [
        RemoteAsset(id: 'act_1048576001', name: '$companyName – Main', subtitle: 'act_1048576001 · INR'),
        const RemoteAsset(id: 'act_1048576002', name: 'Launch Campaigns', subtitle: 'act_1048576002 · INR'),
      ],
      pages: const [
        RemoteAsset(id: '112233445566', name: 'Etor Living Communities', subtitle: 'Facebook Page'),
        RemoteAsset(id: '112233445577', name: 'Etor Farms', subtitle: 'Facebook Page'),
      ],
      instagramAccounts: const [
        RemoteAsset(id: '17841400000000001', name: '@etorfarms.official', subtitle: 'Business account'),
      ],
    );
  }

  @override
  Future<void> connectMeta({
    required String setupId,
    required String adAccountId,
    required String pageId,
    String? instagramId,
    required String verifyToken,
    required String privacyPolicyUrl,
  }) =>
      _latency();

  @override
  Future<String> testMeta() async {
    await _latency();
    return 'Token valid · ads_management, leads_retrieval granted · webhook subscribed';
  }

  @override
  Future<void> disconnectMeta() => _latency();

  @override
  Future<GoogleAssets> verifyGoogle({
    required String clientId,
    String? clientSecret,
    String? refreshToken,
    String? developerToken,
    required String customerId,
    String? loginCustomerId,
  }) async {
    await _latency();
    final err = CredentialRules.googleClientId(clientId) ??
        (clientSecret == null ? null : CredentialRules.googleSecret(clientSecret)) ??
        (refreshToken == null ? null : CredentialRules.googleRefreshToken(refreshToken)) ??
        (developerToken == null ? null : CredentialRules.googleDevToken(developerToken)) ??
        CredentialRules.customerId(customerId) ??
        CredentialRules.customerId(loginCustomerId ?? '', optional: true);
    if (err != null) throw IntegrationException(err);
    return GoogleAssets(
      setupId: 'demo_${CredentialRules.randomToken(8)}',
      channels: [
        RemoteAsset(id: 'UC_etor_main', name: companyName, subtitle: 'YouTube channel'),
        const RemoteAsset(id: 'UC_etor_tours', name: 'Etor Plot Tours', subtitle: 'YouTube channel'),
      ],
    );
  }

  @override
  Future<void> connectGoogle({required String setupId, required String channelId, required String webhookKey}) =>
      _latency();

  @override
  Future<String> testGoogle() async {
    await _latency();
    return 'Developer token active · customer accessible · lead form webhook ready';
  }

  @override
  Future<void> disconnectGoogle() => _latency();
}

/// Real backend over HTTPS (JSON). Secrets go to the server once and are never
/// persisted on the device.
class HttpIntegrationService implements IntegrationService {
  HttpIntegrationService({required this.baseUrl, required this.workspaceId, this.authToken});

  final String baseUrl;
  final String workspaceId;

  /// Session token of the signed-in admin (wire up when auth is added).
  final String? authToken;

  Future<Map<String, dynamic>> _call(String method, String path, [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');
    if (uri.scheme != 'https') throw IntegrationException('Server URL must use https://');
    final client = http.Client();
    try {
      final req = http.Request(method, uri)
        ..headers['Content-Type'] = 'application/json'
        ..headers['Accept'] = 'application/json';
      if (workspaceId.isNotEmpty) req.headers['X-Workspace-Id'] = workspaceId;
      if (authToken != null) req.headers['Authorization'] = 'Bearer $authToken';
      if (body != null) req.body = jsonEncode(body);
      final res = await http.Response.fromStream(await client.send(req).timeout(const Duration(seconds: 30)));
      final text = utf8.decode(res.bodyBytes);
      final json = text.isEmpty ? <String, dynamic>{} : (jsonDecode(text) as Map).cast<String, dynamic>();
      if (res.statusCode >= 400) {
        throw IntegrationException(json['message'] as String? ?? 'Server error (${res.statusCode})');
      }
      return json;
    } on IntegrationException {
      rethrow;
    } on TimeoutException {
      throw IntegrationException('Server took too long to respond');
    } on http.ClientException {
      throw IntegrationException('Can\'t reach the server. Check the URL and your internet.');
    } on FormatException {
      throw IntegrationException('Server sent an unexpected response');
    } catch (e) {
      throw IntegrationException('Connection failed: $e');
    } finally {
      client.close();
    }
  }

  List<RemoteAsset> _assets(dynamic list) =>
      (list as List? ?? []).map((e) => RemoteAsset.fromJson((e as Map).cast<String, dynamic>())).toList();

  @override
  Future<String> testServer() async {
    final j = await _call('GET', '/health');
    return j['message'] as String? ?? 'Server reachable';
  }

  @override
  Future<MetaAssets> verifyMeta({required String appId, String? appSecret, String? systemUserToken}) async {
    final j = await _call('POST', '/integrations/meta/verify', {
      'appId': appId.trim(),
      'appSecret': ?appSecret?.trim(),
      'systemUserToken': ?systemUserToken?.trim(),
    });
    return MetaAssets(
      setupId: j['setupId'] as String,
      adAccounts: _assets(j['adAccounts']),
      pages: _assets(j['pages']),
      instagramAccounts: _assets(j['instagramAccounts']),
    );
  }

  @override
  Future<void> connectMeta({
    required String setupId,
    required String adAccountId,
    required String pageId,
    String? instagramId,
    required String verifyToken,
    required String privacyPolicyUrl,
  }) =>
      _call('POST', '/integrations/meta/connect', {
        'setupId': setupId,
        'adAccountId': adAccountId,
        'pageId': pageId,
        'instagramId': instagramId,
        'verifyToken': verifyToken,
        'privacyPolicyUrl': privacyPolicyUrl,
      });

  @override
  Future<String> testMeta() async =>
      (await _call('POST', '/integrations/meta/test'))['message'] as String? ?? 'Meta connection OK';

  @override
  Future<void> disconnectMeta() => _call('DELETE', '/integrations/meta');

  @override
  Future<GoogleAssets> verifyGoogle({
    required String clientId,
    String? clientSecret,
    String? refreshToken,
    String? developerToken,
    required String customerId,
    String? loginCustomerId,
  }) async {
    final j = await _call('POST', '/integrations/google/verify', {
      'clientId': clientId.trim(),
      'clientSecret': ?clientSecret?.trim(),
      'refreshToken': ?refreshToken?.trim(),
      'developerToken': ?developerToken?.trim(),
      'customerId': customerId.replaceAll('-', '').trim(),
      if (loginCustomerId != null && loginCustomerId.trim().isNotEmpty)
        'loginCustomerId': loginCustomerId.replaceAll('-', '').trim(),
    });
    return GoogleAssets(setupId: j['setupId'] as String, channels: _assets(j['channels']));
  }

  @override
  Future<void> connectGoogle({required String setupId, required String channelId, required String webhookKey}) =>
      _call('POST', '/integrations/google/connect', {
        'setupId': setupId,
        'channelId': channelId,
        'webhookKey': webhookKey,
      });

  @override
  Future<String> testGoogle() async =>
      (await _call('POST', '/integrations/google/test'))['message'] as String? ?? 'Google Ads connection OK';

  @override
  Future<void> disconnectGoogle() => _call('DELETE', '/integrations/google');
}
