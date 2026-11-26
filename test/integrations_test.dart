import 'dart:convert';

import 'package:etor_sales/data/integration_service.dart';
import 'package:etor_sales/data/models/integration.dart';
import 'package:etor_sales/data/models/platform.dart';
import 'package:etor_sales/data/repository.dart';
import 'package:etor_sales/main.dart';
import 'package:etor_sales/screens/integrations/google_setup_screen.dart';
import 'package:etor_sales/screens/integrations/integrations_screen.dart';
import 'package:etor_sales/screens/integrations/meta_setup_screen.dart';
import 'package:etor_sales/screens/integrations/workspace_screen.dart';
import 'package:etor_sales/screens/profile/profile_screen.dart';
import 'package:etor_sales/state/app_state.dart';
import 'package:etor_sales/widgets/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _validToken =
    'EAAGm0PX4ZCpsBAKLZCZBZAhK3h0eT8yQ4u3X9wP1mVq7Zr5sYtUuVwXxYyZz0123456789abcdEFGH';
const _validSecret = '0123456789abcdef0123456789abcdef';

Future<AppState> _state() async {
  final s = AppState(await Repository.open());
  await s.load();
  s.setSimulateLeads(false);
  s.completeOnboarding();
  return s;
}

Future<void> _frames(WidgetTester t, [int n = 30]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('credential rules', () {
    test('Meta', () {
      expect(CredentialRules.metaAppId('1234567890123456'), isNull);
      expect(CredentialRules.metaAppId('abc'), isNotNull);
      expect(CredentialRules.metaAppSecret(_validSecret), isNull);
      expect(CredentialRules.metaAppSecret('short'), isNotNull);
      expect(CredentialRules.metaAppSecret('', optional: true), isNull);
      expect(CredentialRules.metaToken(_validToken), isNull);
      expect(CredentialRules.metaToken('xyz'), isNotNull);
    });

    test('Google', () {
      expect(CredentialRules.googleClientId('123-abc.apps.googleusercontent.com'), isNull);
      expect(CredentialRules.googleClientId('nope'), isNotNull);
      expect(CredentialRules.googleRefreshToken('1//0gAbCdEf'), isNull);
      expect(CredentialRules.googleDevToken('AbCdEfGhIjKlMnOpQrStUv'), isNull);
      expect(CredentialRules.customerId('123-456-7890'), isNull);
      expect(CredentialRules.customerId('123'), isNotNull);
      expect(CredentialRules.customerId('', optional: true), isNull);
      expect(CredentialRules.httpsUrl('https://api.etor.in'), isNull);
      expect(CredentialRules.httpsUrl('http://api.etor.in'), isNotNull);
    });

    test('maskSecret shows only first 3 + last 4', () {
      expect(maskSecret(_validToken), 'EAA…EFGH');
      expect(maskSecret('short'), '••••');
    });
  });

  test('seeded config: Meta connected, Google not; platforms follow integrations', () async {
    final s = await _state();
    expect(s.integrations.meta.isConnected, isTrue);
    expect(s.integrations.google.isConnected, isFalse);
    expect(s.account(AdPlatform.facebook).connected, isTrue);
    expect(s.account(AdPlatform.youtube).connected, isFalse);

    s.integrations.meta = MetaIntegration();
    s.saveIntegrations();
    expect(s.account(AdPlatform.facebook).connected, isFalse);
    expect(s.account(AdPlatform.instagram).connected, isFalse);
    s.dispose();
  });

  test('live mode uses the HTTPS client, demo mode the simulator', () async {
    final s = await _state();
    expect(s.integrationService, isA<DemoIntegrationService>());
    s.integrations.workspace
      ..mode = IntegrationMode.live
      ..apiBaseUrl = 'https://api.example.com';
    expect(s.integrationService, isA<HttpIntegrationService>());
    s.dispose();
  });

  test('demo verify rejects bad credentials with a clear message', () async {
    final svc = DemoIntegrationService('Etor');
    expect(
      () => svc.verifyMeta(appId: '123', appSecret: _validSecret, systemUserToken: _validToken),
      throwsA(isA<IntegrationException>()),
    );
    final ok = await svc.verifyMeta(appId: '1234567890123456', appSecret: _validSecret, systemUserToken: _validToken);
    expect(ok.adAccounts, isNotEmpty);
    expect(ok.pages, isNotEmpty);
  });

  testWidgets('Meta wizard (demo): verify → pick → finish; raw secrets never persisted', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    late AppState s;
    await tester.runAsync(() async => s = await _state());
    // Start from disconnected so the wizard runs a full first-time connect.
    s.integrations.meta = MetaIntegration();
    s.saveIntegrations();

    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: const EtorSalesApp()));
    await tester.pump(const Duration(seconds: 1));
    rootNavigatorKey.currentState!.push(MaterialPageRoute(builder: (_) => const MetaSetupScreen()));
    await _frames(tester);

    expect(find.text('Connect Meta'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1234567890123456');
    await tester.enterText(fields.at(1), _validSecret);
    await tester.enterText(fields.at(2), _validToken);
    await tester.tap(find.text('Verify credentials'));
    await _frames(tester, 40);

    // Step 2: assets (single IG auto-selected; pick ad account + page).
    expect(find.text('Ad account (billing)'), findsOneWidget);
    await tester.tap(find.text('Etor Farms – Main'));
    await tester.tap(find.text('Etor Living Communities'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await _frames(tester);

    // Step 3: webhook + privacy policy.
    expect(find.text('Callback URL'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, 'https://etorfarms.in/privacy');
    await tester.tap(find.text('Finish & connect'));
    await _frames(tester, 40);

    final m = s.integrations.meta;
    expect(m.isConnected, isTrue);
    expect(m.tokenHint, 'EAA…EFGH');
    expect(m.adAccount?.name, 'Etor Farms – Main');
    expect(s.account(AdPlatform.facebook).connected, isTrue);

    // Nothing stored on the device contains the raw secrets.
    final prefs = await SharedPreferences.getInstance();
    final dump = jsonEncode({for (final k in prefs.getKeys()) k: prefs.get(k).toString()});
    expect(dump.contains(_validToken), isFalse);
    expect(dump.contains(_validSecret), isFalse);

    Toast.hide();
    s.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('integration screens lay out; reps cannot see Integrations', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    late AppState s;
    await tester.runAsync(() async => s = await _state());
    await tester.pumpWidget(ChangeNotifierProvider.value(value: s, child: const EtorSalesApp()));
    await tester.pump(const Duration(seconds: 1));
    final nav = rootNavigatorKey.currentState!;

    for (final screen in const [IntegrationsScreen(), WorkspaceScreen(), MetaSetupScreen(), GoogleSetupScreen()]) {
      nav.push(MaterialPageRoute(builder: (_) => screen));
      await _frames(tester);
      nav.pop();
      await _frames(tester);
    }

    nav.push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
    await _frames(tester);
    await tester.scrollUntilVisible(find.text('Admin access'), 300, scrollable: find.byType(Scrollable).last);
    await _frames(tester, 5);
    expect(find.text('Integrations'), findsOneWidget);
    s.setAdmin(false);
    await _frames(tester, 5);
    expect(find.text('Integrations'), findsNothing);
    expect(find.text('Managed by your company admin'), findsOneWidget);

    Toast.hide();
    s.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
