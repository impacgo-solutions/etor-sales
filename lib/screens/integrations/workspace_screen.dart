import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/integration_service.dart';
import '../../data/models/integration.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/integration_fields.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';

/// Company + server settings — what makes the app reusable for any company.
class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  final _form = GlobalKey<FormState>();
  late final WorkspaceConfig _ws = context.read<AppState>().integrations.workspace;
  late final _company = TextEditingController(text: _ws.companyName);
  late final _url = TextEditingController(text: _ws.apiBaseUrl);
  late final _workspaceId = TextEditingController(text: _ws.workspaceId);
  late IntegrationMode _mode = _ws.mode;
  bool _testing = false;
  String? _testResult;
  bool? _testOk;

  @override
  void dispose() {
    _company.dispose();
    _url.dispose();
    _workspaceId.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    if (_mode == IntegrationMode.live && CredentialRules.httpsUrl(_url.text) != null) {
      _form.currentState!.validate();
      return;
    }
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final service = _mode == IntegrationMode.live
        ? HttpIntegrationService(baseUrl: _url.text.trim(), workspaceId: _workspaceId.text.trim())
        : DemoIntegrationService(_company.text.trim());
    try {
      final msg = await service.testServer();
      setState(() {
        _testOk = true;
        _testResult = msg;
      });
    } on IntegrationException catch (e) {
      setState(() {
        _testOk = false;
        _testResult = e.message;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    final s = context.read<AppState>();
    final cfg = s.integrations;
    final serverChanged =
        _url.text.trim() != _ws.apiBaseUrl || _mode != _ws.mode || _workspaceId.text.trim() != _ws.workspaceId;
    final anyConnected = cfg.meta.isConnected || cfg.google.isConnected;

    if (serverChanged && anyConnected) {
      final ok = await confirmDialog(
        context,
        title: 'Switch server?',
        message: 'Connected ad accounts live on the old server. After switching, reconnect Meta and Google Ads on the new one.',
        confirm: 'Switch',
        icon: PhosphorIconsDuotone.swap,
      );
      if (!ok) return;
      if (cfg.meta.isConnected) cfg.meta.status = IntegrationStatus.needsAttention;
      if (cfg.google.isConnected) cfg.google.status = IntegrationStatus.needsAttention;
    }

    _ws
      ..companyName = _company.text.trim()
      ..apiBaseUrl = _url.text.trim().replaceAll(RegExp(r'/+$'), '')
      ..workspaceId = _workspaceId.text.trim()
      ..mode = _mode;
    if (_testOk != null) {
      _ws
        ..lastTestOk = _testOk
        ..lastTestedAt = DateTime.now();
    }
    s.updateProfile(company: _ws.companyName);
    s.saveIntegrations();
    if (!mounted) return;
    Navigator.pop(context);
    Toast.show('Workspace saved');
  }

  @override
  Widget build(BuildContext context) {
    final live = _mode == IntegrationMode.live;
    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(icon: PhosphorIconsBold.x, onTap: () => Navigator.pop(context)),
        title: const Text('Workspace'),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              const IntegrationLabel('Company name', required: true),
              TextFormField(
                controller: _company,
                textCapitalization: TextCapitalization.words,
                style: AppText.bodyMd,
                decoration: const InputDecoration(
                  hintText: 'e.g. Etor Farms',
                  prefixIcon: Icon(PhosphorIconsRegular.buildings, size: 20),
                ),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Enter the company name' : null,
              ),
              const SizedBox(height: 22),
              const IntegrationLabel('Mode', helper: 'Demo simulates everything on this phone. Live talks to your server.'),
              Row(
                children: [
                  Expanded(
                    child: _ModeOption(
                      icon: PhosphorIconsDuotone.flask,
                      title: 'Demo',
                      subtitle: 'No server needed',
                      selected: !live,
                      onTap: () => setState(() {
                        _mode = IntegrationMode.demo;
                        _testResult = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ModeOption(
                      icon: PhosphorIconsDuotone.cloudCheck,
                      title: 'Live',
                      subtitle: 'Your company server',
                      selected: live,
                      onTap: () => setState(() {
                        _mode = IntegrationMode.live;
                        _testResult = null;
                      }),
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                alignment: Alignment.topCenter,
                child: live
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 22),
                          const IntegrationLabel('Server URL',
                              required: true, helper: 'Your backend address, provided by your developer'),
                          TextFormField(
                            controller: _url,
                            keyboardType: TextInputType.url,
                            autocorrect: false,
                            style: AppText.bodyMd,
                            decoration: const InputDecoration(
                              hintText: 'https://api.yourcompany.com',
                              prefixIcon: Icon(PhosphorIconsRegular.globe, size: 20),
                            ),
                            validator: (v) => live ? CredentialRules.httpsUrl(v ?? '') : null,
                          ),
                          const SizedBox(height: 18),
                          const IntegrationLabel('Workspace ID',
                              helper: 'Optional — only if one server hosts several companies'),
                          TextFormField(
                            controller: _workspaceId,
                            autocorrect: false,
                            style: AppText.bodyMd,
                            decoration: const InputDecoration(
                              hintText: 'e.g. etor-farms',
                              prefixIcon: Icon(PhosphorIconsRegular.hash, size: 20),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 22),
              AppButton(
                label: 'Test connection',
                icon: PhosphorIconsBold.pulse,
                variant: ButtonVariant.outline,
                loading: _testing,
                loadingLabel: 'Testing…',
                onPressed: _test,
              ),
              if (_testResult != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _testOk == true ? AppColors.primaryTint : AppColors.errorTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(_testOk == true ? PhosphorIconsFill.checkCircle : PhosphorIconsFill.xCircle,
                          size: 18, color: _testOk == true ? AppColors.primary : AppColors.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_testResult!,
                            style: AppText.labelMd.c(_testOk == true ? AppColors.onPrimaryFixedVariant : AppColors.error)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              AppButton(label: 'Save workspace', icon: PhosphorIconsBold.check, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.primary : AppColors.surfaceHigh, width: selected ? 2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: selected ? AppColors.primary : AppColors.textSecondary),
                const Spacer(),
                Icon(selected ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
                    size: 20, color: selected ? AppColors.primary : AppColors.surfaceHighest),
              ],
            ),
            const SizedBox(height: 10),
            Text(title, style: AppText.bodyLg.w(FontWeight.w700)),
            Text(subtitle, style: AppText.caption.s(12)),
          ],
        ),
      ),
    );
  }
}
