import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/integration_service.dart';
import '../../data/models/integration.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/integration_fields.dart';
import '../../widgets/toast.dart';

/// 3-step Google Ads setup: credentials → YouTube channel → lead webhook.
class GoogleSetupScreen extends StatefulWidget {
  const GoogleSetupScreen({super.key});

  @override
  State<GoogleSetupScreen> createState() => _GoogleSetupScreenState();
}

/// Formats 1234567890 → 123-456-7890 while typing.
class _CustomerIdFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll(RegExp(r'\D'), '');
    final t = d.length > 10 ? d.substring(0, 10) : d;
    final b = StringBuffer();
    for (var i = 0; i < t.length; i++) {
      if (i == 3 || i == 6) b.write('-');
      b.write(t[i]);
    }
    final s = b.toString();
    return TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
  }
}

class _GoogleSetupScreenState extends State<GoogleSetupScreen> {
  static const _steps = ['Credentials', 'Channel', 'Leads'];

  final _credForm = GlobalKey<FormState>();
  late final GoogleIntegration _current = context.read<AppState>().integrations.google;
  late final bool _updating = _current.status != IntegrationStatus.notConnected;

  final _devToken = TextEditingController();
  late final _clientId = TextEditingController(text: _current.clientId);
  final _clientSecret = TextEditingController();
  final _refresh = TextEditingController();
  late final _customer = TextEditingController(text: _current.customerId);
  late final _manager = TextEditingController(text: _current.loginCustomerId);
  late String _webhookKey = _current.webhookKey.isEmpty ? CredentialRules.randomToken(24) : _current.webhookKey;

  int _step = 0;
  bool _busy = false;
  String? _error;
  GoogleAssets? _assets;
  RemoteAsset? _channel;

  @override
  void dispose() {
    for (final c in [_devToken, _clientId, _clientSecret, _refresh, _customer, _manager]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _optional(String v) => v.trim().isEmpty ? null : v.trim();

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    if (!_credForm.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final a = await context.read<AppState>().integrationService.verifyGoogle(
            clientId: _clientId.text,
            clientSecret: _optional(_clientSecret.text),
            refreshToken: _optional(_refresh.text),
            developerToken: _optional(_devToken.text),
            customerId: _customer.text,
            loginCustomerId: _optional(_manager.text),
          );
      setState(() {
        _assets = a;
        _channel = a.channels.where((c) => c.id == _current.channel?.id).firstOrNull ??
            (a.channels.length == 1 ? a.channels.first : null);
        _step = 1;
      });
      HapticFeedback.mediumImpact();
    } on IntegrationException catch (e) {
      setState(() => _error = e.message);
      HapticFeedback.heavyImpact();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toLeads() {
    if (_channel == null) {
      setState(() => _error = 'Choose the YouTube channel ads will run from');
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() {
      _error = null;
      _step = 2;
    });
  }

  Future<void> _finish() async {
    final s = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await s.integrationService.connectGoogle(setupId: _assets!.setupId, channelId: _channel!.id, webhookKey: _webhookKey);
      final now = DateTime.now();
      String? hint(TextEditingController c, String? old) => c.text.trim().isEmpty ? old : maskSecret(c.text);
      s.integrations.google = GoogleIntegration(
        status: IntegrationStatus.connected,
        clientId: _clientId.text.trim(),
        developerTokenHint: hint(_devToken, _current.developerTokenHint),
        clientSecretHint: hint(_clientSecret, _current.clientSecretHint),
        refreshTokenHint: hint(_refresh, _current.refreshTokenHint),
        customerId: _customer.text.trim(),
        loginCustomerId: _manager.text.trim(),
        channel: _channel,
        webhookKey: _webhookKey,
        connectedAt: _current.connectedAt ?? now,
        lastVerifiedAt: now,
        updatedBy: s.profile.name,
      );
      for (final c in [_devToken, _clientSecret, _refresh]) {
        c.clear(); // raw secrets never persisted
      }
      s.saveIntegrations();
      if (!mounted) return;
      Navigator.pop(context);
      Toast.show(_updating ? 'Google Ads connection updated' : 'Google Ads connected · YouTube ready');
    } on IntegrationException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (_step == 0 || _busy) {
      Navigator.pop(context);
    } else {
      setState(() {
        _error = null;
        _step--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.read<AppState>().integrations.workspace;
    return PopScope(
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: CircleIconButton(
            icon: _step == 0 ? PhosphorIconsBold.x : PhosphorIconsBold.caretLeft,
            onTap: _back,
          ),
          title: Text(_updating ? 'Update Google Ads' : 'Connect Google Ads'),
        ),
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                child: StepIndicator(steps: _steps, current: _step),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: switch (_step) {
                      0 => _credentials(),
                      1 => _channelStep(),
                      _ => _leads(ws),
                    },
                  ),
                ),
              ),
              _footer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBox() => _error == null
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.errorTint, borderRadius: BorderRadius.circular(14)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(PhosphorIconsFill.warningCircle, size: 18, color: AppColors.error),
              const SizedBox(width: 8),
              Expanded(child: Text(_error!, style: AppText.labelMd.c(AppColors.error))),
            ],
          ),
        );

  Widget _credentials() {
    return Form(
      key: _credForm,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          HelpSteps(
            title: 'Where do I find these?',
            steps: const [
              'Developer token: Google Ads manager account → Admin → API Center.',
              'Client ID & secret: Google Cloud Console → APIs & Services → Credentials → OAuth client.',
              'Refresh token: authorise that client once with the scope https://www.googleapis.com/auth/adwords.',
              'Customer ID: shown at the top-right of Google Ads (123-456-7890). Add the Manager ID only if you use a manager (MCC) account.',
            ],
            linkLabel: 'Open Google guide',
            onLink: () => launchUrl(
              Uri.parse('https://developers.google.com/google-ads/api/docs/get-started/onboarding'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          const SizedBox(height: 20),
          SecretField(
            controller: _devToken,
            label: 'Developer token',
            hint: '22-character token',
            currentHint: _current.developerTokenHint,
            validator: (v) => CredentialRules.googleDevToken(v, optional: _current.developerTokenHint != null),
          ),
          const SizedBox(height: 18),
          const IntegrationLabel('OAuth client ID', required: true),
          TextFormField(
            controller: _clientId,
            autocorrect: false,
            style: AppText.bodyMd,
            decoration: const InputDecoration(hintText: 'xxxx.apps.googleusercontent.com', prefixIcon: Icon(PhosphorIconsRegular.identificationCard, size: 20)),
            validator: (v) => CredentialRules.googleClientId(v ?? ''),
          ),
          const SizedBox(height: 18),
          SecretField(
            controller: _clientSecret,
            label: 'OAuth client secret',
            hint: 'GOCSPX-…',
            currentHint: _current.clientSecretHint,
            validator: (v) => CredentialRules.googleSecret(v, optional: _current.clientSecretHint != null),
          ),
          const SizedBox(height: 18),
          SecretField(
            controller: _refresh,
            label: 'Refresh token',
            hint: '1//…',
            currentHint: _current.refreshTokenHint,
            validator: (v) => CredentialRules.googleRefreshToken(v, optional: _current.refreshTokenHint != null),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const IntegrationLabel('Customer ID', required: true),
                    TextFormField(
                      controller: _customer,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_CustomerIdFormatter()],
                      style: AppText.bodyMd,
                      decoration: const InputDecoration(hintText: '123-456-7890'),
                      validator: (v) => CredentialRules.customerId(v ?? ''),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const IntegrationLabel('Manager ID'),
                    TextFormField(
                      controller: _manager,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_CustomerIdFormatter()],
                      style: AppText.bodyMd,
                      decoration: const InputDecoration(hintText: 'Optional'),
                      validator: (v) => CredentialRules.customerId(v ?? '', optional: true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _errorBox(),
        ],
      ),
    );
  }

  Widget _channelStep() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('Video ads will run from this channel', style: AppText.labelMd.c(AppColors.textSecondary)),
        const SizedBox(height: 16),
        AssetPicker(
          label: 'YouTube channel',
          assets: _assets!.channels,
          selected: _channel,
          icon: PhosphorIconsDuotone.youtubeLogo,
          onSelect: (v) => setState(() => _channel = v),
        ),
        _errorBox(),
      ],
    );
  }

  Widget _leads(WorkspaceConfig ws) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('So YouTube leads reach the app instantly', style: AppText.labelMd.c(AppColors.textSecondary)),
        const SizedBox(height: 16),
        const HelpSteps(
          title: 'How to set up lead delivery',
          steps: [
            'In Google Ads, open your lead form asset → "Lead delivery option".',
            'Paste the Webhook URL and Key below, then click "Send test data".',
            'New YouTube leads will now appear in the app automatically.',
          ],
        ),
        const SizedBox(height: 18),
        CopyField(label: 'Webhook URL', value: ws.webhookUrl('google')),
        const SizedBox(height: 16),
        CopyField(
          label: 'Key',
          value: _webhookKey,
          helper: 'Google sends this with every lead so the server can trust it',
          onRegenerate: () => setState(() => _webhookKey = CredentialRules.randomToken(24)),
        ),
        _errorBox(),
      ],
    );
  }

  Widget _footer() {
    final (label, icon, action, loadingLabel) = switch (_step) {
      0 => ('Verify credentials', PhosphorIconsBold.shieldCheck, _verify, 'Verifying with Google…'),
      1 => ('Continue', PhosphorIconsBold.arrowRight, _toLeads, null),
      _ => (_updating ? 'Save changes' : 'Finish & connect', PhosphorIconsBold.plugs, _finish, 'Connecting…'),
    };
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: [BoxShadow(color: Color(0x0F000000), blurRadius: 20, offset: Offset(0, -6))],
      ),
      child: AppButton(label: label, icon: icon, loading: _busy, loadingLabel: loadingLabel, onPressed: action),
    );
  }
}
