import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/models/integration.dart';
import '../../data/models/lead.dart';
import '../../data/models/platform.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import '../integrations/integrations_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile;
    final booked = s.statusCounts[LeadStatus.booked] ?? 0;
    final conversion = s.totalLeads == 0 ? 0 : (booked / s.totalLeads * 100);

    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(icon: PhosphorIconsBold.caretLeft, onTap: () => Navigator.pop(context)),
        title: const Text('Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          // ---------------- identity
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                InitialsAvatar(p.name, size: 84, gradient: true),
                const SizedBox(height: 14),
                Text(p.name, style: AppText.headlineMd.w(FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${p.role} · ${p.company}', style: AppText.labelMd.c(AppColors.textSecondary)),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Edit profile',
                  icon: PhosphorIconsBold.pencilSimple,
                  variant: ButtonVariant.secondary,
                  height: 40,
                  expand: false,
                  onPressed: () => _editProfile(context, s),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // ---------------- performance
          Row(
            children: [
              _Metric(label: 'Leads', value: '${s.totalLeads}'),
              const SizedBox(width: 10),
              _Metric(label: 'Booked', value: '$booked'),
              const SizedBox(width: 10),
              _Metric(label: 'Conversion', value: '${conversion.toStringAsFixed(1)}%'),
            ],
          ),
          const SizedBox(height: 24),
          _SectionTitle('Contact'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Tile(icon: PhosphorIconsDuotone.phone, title: 'Phone', value: p.phone.isEmpty ? 'Add phone' : Fmt.phone(p.phone)),
                const Divider(indent: 56),
                _Tile(icon: PhosphorIconsDuotone.envelopeSimple, title: 'Email', value: p.email.isEmpty ? 'Add email' : p.email),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle('Ad platforms'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final pl in AdPlatform.values) ...[
                  _AccountTile(platform: pl),
                  const Divider(indent: 64),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsDuotone.shieldCheck, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.isAdmin ? 'Managed by you in Company → Integrations' : 'Managed by your company admin',
                          style: AppText.caption.s(12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle('Company'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                if (s.isAdmin) ...[
                  _Tile(
                    icon: PhosphorIconsDuotone.plugsConnected,
                    title: 'Integrations',
                    value: _integrationSummary(s),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const IntegrationsScreen()),
                    ),
                  ),
                  const Divider(indent: 64),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  child: Row(
                    children: [
                      const _IconBox(PhosphorIconsDuotone.userGear),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Admin access', style: AppText.bodyLg),
                            Text(s.isAdmin ? 'Can manage company integrations' : 'Sales rep view', style: AppText.caption),
                          ],
                        ),
                      ),
                      Switch(value: s.isAdmin, onChanged: s.setAdmin),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle('Preferences'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  child: Row(
                    children: [
                      const _IconBox(PhosphorIconsDuotone.broadcast),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Live lead simulation', style: AppText.bodyLg),
                            Text('Demo: live ads generate sample leads in real time', style: AppText.caption),
                          ],
                        ),
                      ),
                      Switch(value: s.simulateLeads, onChanged: s.setSimulateLeads),
                    ],
                  ),
                ),
                const Divider(indent: 64),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  child: Row(
                    children: [
                      const _IconBox(PhosphorIconsDuotone.lightbulb),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Upload tips', style: AppText.bodyLg),
                            Text('Show tips & examples on New Upload', style: AppText.caption),
                          ],
                        ),
                      ),
                      Switch(value: s.showUploadTips, onChanged: s.setShowUploadTips),
                    ],
                  ),
                ),
                const Divider(indent: 64),
                _Tile(
                  icon: PhosphorIconsDuotone.playCircle,
                  title: 'Replay welcome tour',
                  value: 'See how Etor Sales works',
                  onTap: () {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    s.replayOnboarding();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle('Data'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Tile(
                  icon: PhosphorIconsDuotone.arrowCounterClockwise,
                  title: 'Reset demo data',
                  value: 'Restore the sample pipeline',
                  onTap: () async {
                    final ok = await confirmDialog(context,
                        title: 'Reset demo data?',
                        message: 'All uploads, leads and notifications will be replaced with the sample data.',
                        confirm: 'Reset');
                    if (ok) {
                      await s.resetDemoData();
                      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                      Toast.show('Demo data restored');
                    }
                  },
                ),
                const Divider(indent: 56),
                _Tile(
                  icon: PhosphorIconsDuotone.trash,
                  title: 'Clear all data',
                  value: 'Start fresh with an empty pipeline',
                  destructive: true,
                  onTap: () async {
                    final ok = await confirmDialog(context,
                        title: 'Clear everything?',
                        message: 'This permanently deletes all uploads, leads and notifications on this device.',
                        confirm: 'Delete all',
                        destructive: true,
                        icon: PhosphorIconsDuotone.trash);
                    if (ok) {
                      await s.clearAllData();
                      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                      Toast.show('All data cleared', icon: PhosphorIconsFill.trash, iconColor: AppColors.hot);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: Column(
              children: [
                const BrandMark(size: 30),
                const SizedBox(height: 8),
                Text('Etor Sales · v1.0.0', style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _editProfile(BuildContext context, AppState s) {
    final name = TextEditingController(text: s.profile.name);
    final role = TextEditingController(text: s.profile.role);
    final company = TextEditingController(text: s.profile.company);
    final phone = TextEditingController(text: s.profile.phone);
    final email = TextEditingController(text: s.profile.email);
    final form = GlobalKey<FormState>();
    showAppSheet(
      context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 8),
                Text('Edit profile', style: AppText.headlineMd),
                const SizedBox(height: 16),
                const FieldLabel('Name'),
                TextFormField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                ),
                const SizedBox(height: 14),
                const FieldLabel('Role'),
                TextFormField(controller: role, textCapitalization: TextCapitalization.words),
                const SizedBox(height: 14),
                const FieldLabel('Company'),
                TextFormField(controller: company, textCapitalization: TextCapitalization.words),
                const SizedBox(height: 14),
                const FieldLabel('Phone'),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    return d.isNotEmpty && d.length < 10 ? 'Enter a valid number' : null;
                  },
                ),
                const SizedBox(height: 14),
                const FieldLabel('Email'),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => (v != null && v.isNotEmpty && !RegExp(r'^\S+@\S+\.\S+$').hasMatch(v))
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: 'Save',
                  onPressed: () {
                    if (!form.currentState!.validate()) return;
                    s.updateProfile(
                      name: name.text,
                      role: role.text,
                      company: company.text,
                      phone: phone.text,
                      email: email.text,
                    );
                    Navigator.pop(ctx);
                    Toast.show('Profile updated');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _integrationSummary(AppState s) {
  final i = s.integrations;
  final parts = [
    if (i.meta.isConnected) 'Meta',
    if (i.google.isConnected) 'Google Ads',
  ];
  final attention = i.meta.status == IntegrationStatus.needsAttention || i.google.status == IntegrationStatus.needsAttention;
  if (attention) return 'Needs attention — tap to fix';
  final mode = i.workspace.isLive ? 'Live' : 'Demo';
  return parts.isEmpty ? 'Nothing connected · $mode' : '${parts.join(' & ')} connected · $mode';
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(text.toUpperCase(), style: AppText.overline),
      );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: AppCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          radius: 18,
          child: Column(
            children: [
              Text(value, style: AppText.headlineMd.w(FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label, style: AppText.caption.s(12)),
            ],
          ),
        ),
      );
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon, {this.destructive = false});
  final IconData icon;
  final bool destructive;
  @override
  Widget build(BuildContext context) => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: destructive ? AppColors.errorTint : AppColors.primaryTint,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 19, color: destructive ? AppColors.error : AppColors.primary),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.value, this.onTap, this.destructive = false});
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.99,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            _IconBox(icon, destructive: destructive),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.bodyLg.c(destructive ? AppColors.error : AppColors.textPrimary)),
                  Text(value, style: AppText.caption.s(12)),
                ],
              ),
            ),
            if (onTap != null) const Icon(PhosphorIconsBold.caretRight, size: 14, color: AppColors.textPlaceholder),
          ],
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.platform});
  final AdPlatform platform;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final a = s.account(platform);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          PlatformGlyph(platform, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(platform.label, style: AppText.bodyLg),
                Text(a.connected ? (a.handle ?? 'Connected') : 'Not connected',
                    style: AppText.caption.s(12).c(a.connected ? AppColors.textSecondary : AppColors.textPlaceholder)),
              ],
            ),
          ),
          // Read-only: connections are company-managed in Integrations.
          Icon(
            a.connected ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.minusCircle,
            size: 22,
            color: a.connected ? AppColors.primaryBright : AppColors.textPlaceholder,
          ),
        ],
      ),
    );
  }
}
