import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/integration_service.dart';
import '../../data/models/integration.dart';
import '../../data/models/platform.dart';
import '../../data/models/upload.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import 'google_setup_screen.dart';
import 'meta_setup_screen.dart';
import 'workspace_screen.dart';

/// Admin-only hub for company-managed ad integrations.
class IntegrationsScreen extends StatefulWidget {
  const IntegrationsScreen({super.key});

  @override
  State<IntegrationsScreen> createState() => _IntegrationsScreenState();
}

class _IntegrationsScreenState extends State<IntegrationsScreen> {
  String? _busy; // 'server' | 'meta' | 'google'

  Future<void> _run(String key, Future<String> Function() action, {VoidCallback? onFail}) async {
    setState(() => _busy = key);
    try {
      final msg = await action();
      Toast.show(msg, duration: const Duration(seconds: 4));
    } on IntegrationException catch (e) {
      onFail?.call();
      Toast.show(e.message, icon: PhosphorIconsFill.warningCircle, iconColor: AppColors.warm);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cfg = s.integrations;
    final ws = cfg.workspace;

    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(icon: PhosphorIconsBold.caretLeft, onTap: () => Navigator.pop(context)),
        title: const Text('Integrations'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          // ---------------- security note
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(PhosphorIconsDuotone.shieldCheck, size: 24, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Only admins see this page. Keys are sent securely to your company server and never stored on this phone. Sales reps just log in and boost.',
                    style: AppText.labelMd.c(AppColors.onPrimaryFixedVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _Section('Workspace'),
          _Card(
            icon: const _IconTile(icon: PhosphorIconsFill.buildings, gradient: AppColors.primaryGradient),
            title: ws.companyName,
            status: ws.isLive
                ? (ws.lastTestOk == false ? IntegrationStatus.needsAttention : IntegrationStatus.connected)
                : null,
            statusLabel: ws.isLive ? 'Live server' : 'Demo mode',
            rows: [
              ('Server', ws.apiBaseUrl.isEmpty ? 'Not set (demo)' : ws.apiBaseUrl),
              if (ws.workspaceId.isNotEmpty) ('Workspace ID', ws.workspaceId),
              if (ws.lastTestedAt != null)
                ('Last test', '${ws.lastTestOk == true ? 'Passed' : 'Failed'} · ${Fmt.timeAgo(ws.lastTestedAt!)}'),
            ],
            actions: [
              AppButton(
                label: 'Test',
                icon: PhosphorIconsBold.pulse,
                variant: ButtonVariant.outline,
                height: 40,
                loading: _busy == 'server',
                onPressed: () => _run('server', () async {
                  try {
                    final m = await s.integrationService.testServer();
                    ws
                      ..lastTestedAt = DateTime.now()
                      ..lastTestOk = true;
                    s.saveIntegrations();
                    return m;
                  } on IntegrationException {
                    ws
                      ..lastTestedAt = DateTime.now()
                      ..lastTestOk = false;
                    s.saveIntegrations();
                    rethrow;
                  }
                }),
              ),
              AppButton(
                label: 'Edit',
                icon: PhosphorIconsBold.pencilSimple,
                variant: ButtonVariant.secondary,
                height: 40,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WorkspaceScreen())),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _Section('Ad platforms'),
          _MetaCard(busy: _busy == 'meta', onRun: _run),
          const SizedBox(height: 14),
          _GoogleCard(busy: _busy == 'google', onRun: _run),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.surfaceHigh),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(PhosphorIconsDuotone.storefront, size: 22, color: AppColors.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Setting this app up for another company? Edit the workspace (name + server URL), then connect their Meta and Google accounts here.',
                    style: AppText.labelMd.c(AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

typedef _Runner = Future<void> Function(String key, Future<String> Function() action, {VoidCallback? onFail});

int _liveOn(AppState s, Set<AdPlatform> ps) =>
    s.uploads.where((u) => u.status == UploadStatus.live && u.platforms.any(ps.contains)).length;

class _MetaCard extends StatelessWidget {
  const _MetaCard({required this.busy, required this.onRun});
  final bool busy;
  final _Runner onRun;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final m = s.integrations.meta;
    final connected = m.status != IntegrationStatus.notConnected;

    void openSetup() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MetaSetupScreen()));

    return _Card(
      icon: const SizedBox(
        width: 44,
        height: 44,
        child: Stack(children: [
          PlatformGlyph(AdPlatform.facebook, size: 32),
          Positioned(right: 0, bottom: 0, child: PlatformGlyph(AdPlatform.instagram, size: 24, ring: AppColors.surface)),
        ]),
      ),
      title: 'Meta · Facebook & Instagram',
      status: m.status,
      rows: connected
          ? [
              ('Ad account', m.adAccount?.name ?? '—'),
              ('Facebook Page', m.page?.name ?? '—'),
              ('Instagram', m.instagram?.name ?? 'Not linked'),
              ('Access token', m.tokenHint ?? '—'),
              if (m.lastVerifiedAt != null) ('Last verified', Fmt.timeAgo(m.lastVerifiedAt!)),
            ]
          : [('What you need', 'App ID, App secret and a System User token from Meta Business Settings')],
      actions: connected
          ? [
              AppButton(
                label: 'Test',
                icon: PhosphorIconsBold.pulse,
                variant: ButtonVariant.outline,
                height: 40,
                loading: busy,
                onPressed: () => onRun('meta', () async {
                  final msg = await s.integrationService.testMeta();
                  m
                    ..status = IntegrationStatus.connected
                    ..lastVerifiedAt = DateTime.now();
                  s.saveIntegrations();
                  return msg;
                }, onFail: () {
                  m.status = IntegrationStatus.needsAttention;
                  s.saveIntegrations();
                }),
              ),
              AppButton(
                label: 'Update',
                icon: PhosphorIconsBold.key,
                variant: ButtonVariant.secondary,
                height: 40,
                onPressed: openSetup,
              ),
              AppButton(
                label: 'Disconnect',
                variant: ButtonVariant.danger,
                height: 40,
                onPressed: () async {
                  final live = _liveOn(s, {AdPlatform.facebook, AdPlatform.instagram});
                  final ok = await confirmDialog(
                    context,
                    title: 'Disconnect Meta?',
                    message:
                        '${live > 0 ? '$live live campaign${live == 1 ? '' : 's'} on Facebook/Instagram will stop syncing. ' : ''}Reps won\'t be able to boost on Facebook or Instagram until you reconnect. Existing leads are kept.',
                    confirm: 'Disconnect',
                    destructive: true,
                    icon: PhosphorIconsDuotone.plugsConnected,
                  );
                  if (!ok) return;
                  await onRun('meta', () async {
                    await s.integrationService.disconnectMeta();
                    s.integrations.meta = MetaIntegration(
                      appId: m.appId,
                      verifyToken: m.verifyToken,
                      privacyPolicyUrl: m.privacyPolicyUrl,
                    );
                    s.saveIntegrations();
                    return 'Meta disconnected';
                  });
                },
              ),
            ]
          : [AppButton(label: 'Connect Meta', icon: PhosphorIconsBold.plugs, height: 44, onPressed: openSetup)],
    );
  }
}

class _GoogleCard extends StatelessWidget {
  const _GoogleCard({required this.busy, required this.onRun});
  final bool busy;
  final _Runner onRun;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final g = s.integrations.google;
    final connected = g.status != IntegrationStatus.notConnected;

    void openSetup() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GoogleSetupScreen()));

    return _Card(
      icon: const PlatformGlyph(AdPlatform.youtube, size: 44),
      title: 'Google Ads · YouTube',
      status: g.status,
      rows: connected
          ? [
              ('Customer ID', g.customerId),
              if (g.loginCustomerId.isNotEmpty) ('Manager ID', g.loginCustomerId),
              ('YouTube channel', g.channel?.name ?? '—'),
              ('Developer token', g.developerTokenHint ?? '—'),
              if (g.lastVerifiedAt != null) ('Last verified', Fmt.timeAgo(g.lastVerifiedAt!)),
            ]
          : [('What you need', 'Developer token, OAuth client, refresh token and your Google Ads customer ID')],
      actions: connected
          ? [
              AppButton(
                label: 'Test',
                icon: PhosphorIconsBold.pulse,
                variant: ButtonVariant.outline,
                height: 40,
                loading: busy,
                onPressed: () => onRun('google', () async {
                  final msg = await s.integrationService.testGoogle();
                  g
                    ..status = IntegrationStatus.connected
                    ..lastVerifiedAt = DateTime.now();
                  s.saveIntegrations();
                  return msg;
                }, onFail: () {
                  g.status = IntegrationStatus.needsAttention;
                  s.saveIntegrations();
                }),
              ),
              AppButton(
                label: 'Update',
                icon: PhosphorIconsBold.key,
                variant: ButtonVariant.secondary,
                height: 40,
                onPressed: openSetup,
              ),
              AppButton(
                label: 'Disconnect',
                variant: ButtonVariant.danger,
                height: 40,
                onPressed: () async {
                  final live = _liveOn(s, {AdPlatform.youtube});
                  final ok = await confirmDialog(
                    context,
                    title: 'Disconnect Google Ads?',
                    message:
                        '${live > 0 ? '$live live YouTube campaign${live == 1 ? '' : 's'} will stop syncing. ' : ''}Reps won\'t be able to boost on YouTube until you reconnect. Existing leads are kept.',
                    confirm: 'Disconnect',
                    destructive: true,
                    icon: PhosphorIconsDuotone.plugsConnected,
                  );
                  if (!ok) return;
                  await onRun('google', () async {
                    await s.integrationService.disconnectGoogle();
                    s.integrations.google = GoogleIntegration(
                      clientId: g.clientId,
                      customerId: g.customerId,
                      loginCustomerId: g.loginCustomerId,
                      webhookKey: g.webhookKey,
                    );
                    s.saveIntegrations();
                    return 'Google Ads disconnected';
                  });
                },
              ),
            ]
          : [AppButton(label: 'Connect Google Ads', icon: PhosphorIconsBold.plugs, height: 44, onPressed: openSetup)],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(text.toUpperCase(), style: AppText.overline),
      );
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.gradient});
  final IconData icon;
  final Gradient gradient;
  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: Colors.white, size: 22),
      );
}

/// Status pill: Connected / Needs attention / Not connected.
class IntegrationStatusPill extends StatelessWidget {
  const IntegrationStatusPill(this.status, {super.key, this.label});
  final IntegrationStatus? status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, text) = switch (status) {
      IntegrationStatus.connected => (AppColors.primaryTint, AppColors.primary, 'Connected'),
      IntegrationStatus.needsAttention => (AppColors.warmTint, AppColors.warmText, 'Needs attention'),
      IntegrationStatus.notConnected => (AppColors.surfaceLow, AppColors.textSecondary, 'Not connected'),
      null => (AppColors.coldTint, AppColors.coldText, 'Demo'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label ?? text, style: AppText.caption.s(11.5).w(FontWeight.w700).c(fg)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.title,
    required this.status,
    required this.rows,
    required this.actions,
    this.statusLabel,
  });

  final Widget icon;
  final String title;
  final IntegrationStatus? status;
  final String? statusLabel;
  final List<(String, String)> rows;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.bodyLg.w(FontWeight.w700), maxLines: 2),
                    const SizedBox(height: 4),
                    IntegrationStatusPill(status, label: statusLabel),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final (k, v) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 118, child: Text(k, style: AppText.labelMd.c(AppColors.textSecondary))),
                  Expanded(
                    child: Text(v,
                        style: AppText.labelMd.w(FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          if (actions.length == 1)
            actions.first
          else
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  Expanded(child: actions[i]),
                  if (i < actions.length - 1) const SizedBox(width: 8),
                ],
              ],
            ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04);
  }
}
