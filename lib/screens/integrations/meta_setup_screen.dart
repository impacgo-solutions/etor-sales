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

/// 3-step Meta setup: credentials → assets → webhook & lead forms.
class MetaSetupScreen extends StatefulWidget {
  const MetaSetupScreen({super.key});

  @override
  State<MetaSetupScreen> createState() => _MetaSetupScreenState();
}

class _MetaSetupScreenState extends State<MetaSetupScreen> {
  static const _steps = ['Credentials', 'Accounts', 'Leads'];

  final _credForm = GlobalKey<FormState>();
  final _leadForm = GlobalKey<FormState>();
  late final MetaIntegration _current = context.read<AppState>().integrations.meta;
  late final bool _updating = _current.status != IntegrationStatus.notConnected;

  late final _appId = TextEditingController(text: _current.appId);
  final _secret = TextEditingController();
  final _token = TextEditingController();
  late final _privacy = TextEditingController(text: _current.privacyPolicyUrl);
  late String _verifyToken =
      _current.verifyToken.isEmpty ? CredentialRules.randomToken() : _current.verifyToken;

  int _step = 0;
  bool _busy = false;
  String? _error;
  MetaAssets? _assets;
  RemoteAsset? _adAccount;
  RemoteAsset? _page;
  RemoteAsset? _instagram;

  @override
  void dispose() {
    for (final c in [_appId, _secret, _token, _privacy]) {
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
      final a = await context.read<AppState>().integrationService.verifyMeta(
            appId: _appId.text,
            appSecret: _optional(_secret.text),
            systemUserToken: _optional(_token.text),
          );
      RemoteAsset? keep(List<RemoteAsset> list, RemoteAsset? prev) =>
          list.where((x) => x.id == prev?.id).firstOrNull ?? (list.length == 1 ? list.first : null);
      setState(() {
        _assets = a;
        _adAccount = keep(a.adAccounts, _current.adAccount);
        _page = keep(a.pages, _current.page);
        _instagram = keep(a.instagramAccounts, _current.instagram);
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
    if (_adAccount == null || _page == null) {
      setState(() => _error = 'Choose an ad account and a Facebook Page');
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() {
      _error = null;
      _step = 2;
    });
  }

  Future<void> _finish() async {
    FocusScope.of(context).unfocus();
    if (!_leadForm.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    final s = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await s.integrationService.connectMeta(
        setupId: _assets!.setupId,
        adAccountId: _adAccount!.id,
        pageId: _page!.id,
        instagramId: _instagram?.id,
        verifyToken: _verifyToken,
        privacyPolicyUrl: _privacy.text.trim(),
      );
      final now = DateTime.now();
      s.integrations.meta = MetaIntegration(
        status: IntegrationStatus.connected,
        appId: _appId.text.trim(),
        appSecretHint: _secret.text.trim().isEmpty ? _current.appSecretHint : maskSecret(_secret.text),
        tokenHint: _token.text.trim().isEmpty ? _current.tokenHint : maskSecret(_token.text),
        adAccount: _adAccount,
        page: _page,
        instagram: _instagram,
        verifyToken: _verifyToken,
        privacyPolicyUrl: _privacy.text.trim(),
        connectedAt: _current.connectedAt ?? now,
        lastVerifiedAt: now,
        updatedBy: s.profile.name,
      );
      // Raw secrets are dropped here — only masked hints were kept.
      _secret.clear();
      _token.clear();
      s.saveIntegrations();
      if (!mounted) return;
      Navigator.pop(context);
      Toast.show(_updating ? 'Meta connection updated' : 'Meta connected · Facebook & Instagram ready');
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
          title: Text(_updating ? 'Update Meta' : 'Connect Meta'),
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
                      1 => _accounts(),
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
              'Open Meta Business Settings → Users → System users → Add (role: Admin).',
              'Assign assets to the system user: your Ad account, Facebook Page and Instagram account (full control).',
              'Click "Generate token", pick your app, set expiry to Never, and tick: ads_management, ads_read, leads_retrieval, pages_show_list, pages_read_engagement, pages_manage_metadata, business_management, instagram_basic.',
              'Copy the token. App ID and App secret are in your app\'s Dashboard → App settings → Basic.',
            ],
            linkLabel: 'Open Meta guide',
            onLink: () => launchUrl(
              Uri.parse('https://developers.facebook.com/docs/marketing-api/system-users/overview'),
              mode: LaunchMode.externalApplication,
            ),
          ),
          const SizedBox(height: 20),
          const IntegrationLabel('Meta App ID', required: true, helper: 'Public number from your Meta app'),
          TextFormField(
            controller: _appId,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppText.bodyMd,
            decoration: const InputDecoration(hintText: '1234567890123456', prefixIcon: Icon(PhosphorIconsRegular.identificationCard, size: 20)),
            validator: (v) => CredentialRules.metaAppId(v ?? ''),
          ),
          const SizedBox(height: 18),
          SecretField(
            controller: _secret,
            label: 'App secret',
            hint: '32-character secret',
            currentHint: _current.appSecretHint,
            validator: (v) => CredentialRules.metaAppSecret(v, optional: _current.appSecretHint != null),
          ),
          const SizedBox(height: 18),
          SecretField(
            controller: _token,
            label: 'System user access token',
            helper: 'Long token starting with "EAA"',
            hint: 'EAA…',
            currentHint: _current.tokenHint,
            validator: (v) => CredentialRules.metaToken(v, optional: _current.tokenHint != null),
          ),
          _errorBox(),
        ],
      ),
    );
  }

  Widget _accounts() {
    final a = _assets!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('Choose what reps will advertise with', style: AppText.labelMd.c(AppColors.textSecondary)),
        const SizedBox(height: 16),
        AssetPicker(
          label: 'Ad account (billing)',
          assets: a.adAccounts,
          selected: _adAccount,
          icon: PhosphorIconsDuotone.creditCard,
          onSelect: (v) => setState(() => _adAccount = v),
        ),
        const SizedBox(height: 12),
        AssetPicker(
          label: 'Facebook Page (ads run as this Page)',
          assets: a.pages,
          selected: _page,
          icon: PhosphorIconsDuotone.flag,
          onSelect: (v) => setState(() => _page = v),
        ),
        const SizedBox(height: 12),
        AssetPicker(
          label: 'Instagram account',
          assets: a.instagramAccounts,
          selected: _instagram,
          optional: true,
          icon: PhosphorIconsDuotone.instagramLogo,
          onSelect: (v) => setState(() => _instagram = v),
        ),
        _errorBox(),
      ],
    );
  }

  Widget _leads(WorkspaceConfig ws) {
    return Form(
      key: _leadForm,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text('So new leads reach the app instantly', style: AppText.labelMd.c(AppColors.textSecondary)),
          const SizedBox(height: 16),
          HelpSteps(
            title: 'How to set up the webhook',
            steps: const [
              'In your Meta app Dashboard, open Webhooks → choose "Page".',
              'Paste the Callback URL and Verify token below, then click Verify and save.',
              'Subscribe to the "leadgen" field. That\'s it — leads now sync automatically.',
            ],
          ),
          const SizedBox(height: 18),
          CopyField(label: 'Callback URL', value: ws.webhookUrl('meta')),
          const SizedBox(height: 16),
          CopyField(
            label: 'Verify token',
            value: _verifyToken,
            helper: 'Random secret Meta sends back to prove it\'s your webhook',
            onRegenerate: () => setState(() => _verifyToken = CredentialRules.randomToken()),
          ),
          const SizedBox(height: 18),
          const IntegrationLabel('Privacy policy URL', required: true, helper: 'Meta shows this on every lead form'),
          TextFormField(
            controller: _privacy,
            keyboardType: TextInputType.url,
            autocorrect: false,
            style: AppText.bodyMd,
            decoration: const InputDecoration(hintText: 'https://yourcompany.com/privacy', prefixIcon: Icon(PhosphorIconsRegular.link, size: 20)),
            validator: (v) => CredentialRules.httpsUrl(v ?? ''),
          ),
          _errorBox(),
        ],
      ),
    );
  }

  Widget _footer() {
    final (label, icon, action, loadingLabel) = switch (_step) {
      0 => ('Verify credentials', PhosphorIconsBold.shieldCheck, _verify, 'Verifying with Meta…'),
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
