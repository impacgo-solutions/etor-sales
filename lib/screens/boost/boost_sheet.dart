import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/models/platform.dart';
import '../../data/models/upload.dart';
import '../../data/seed.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/media_view.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import '../integrations/integrations_screen.dart';
import 'boost_success_screen.dart';

enum _Phase { idle, activating, done }

/// Campaign configuration sheet: placements, daily budget, duration.
class BoostSheet extends StatefulWidget {
  const BoostSheet({super.key, required this.upload});
  final Upload upload;

  static Future<void> show(BuildContext context, Upload u) => showAppSheet(
        context,
        builder: (_) => FractionallySizedBox(heightFactor: 0.93, child: BoostSheet(upload: u)),
      );

  @override
  State<BoostSheet> createState() => _BoostSheetState();
}

class _BoostSheetState extends State<BoostSheet> {
  static const _dayOptions = [3, 7, 15, 30];
  static const _minBudget = 200.0;
  static const _maxBudget = 10000.0;

  late Set<AdPlatform> _platforms;
  late double _budget = widget.upload.budgetPerDay.toDouble().clamp(_minBudget, _maxBudget);
  late int _days = _dayOptions.contains(widget.upload.days) ? widget.upload.days : 7;
  late String _audience = widget.upload.audience;
  _Phase _phase = _Phase.idle;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    _platforms = widget.upload.platforms.where((p) => s.account(p).connected).toSet();
    if (_platforms.isEmpty) {
      _platforms = AdPlatform.values.where((p) => s.account(p).connected).toSet();
    }
  }

  int get _total => (_budget.round() * _days);

  /// Estimated lead range from a ₹115–₹175 CPL band (farmland vertical benchmark).
  (int, int) get _estimate {
    if (_platforms.isEmpty) return (0, 0);
    final boost = 1 + (_platforms.length - 1) * 0.08;
    return ((_total / 175 * boost).floor(), (_total / 115 * boost).floor());
  }

  Future<void> _toggle(AdPlatform p) async {
    final s = context.read<AppState>();
    if (!s.account(p).connected) {
      // Platforms are company-managed: admins set them up in Integrations.
      if (!s.isAdmin) {
        Toast.show('${p.label} isn\'t connected yet — ask your admin to connect it',
            icon: PhosphorIconsFill.info, iconColor: AppColors.cold);
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const IntegrationsScreen()));
      if (mounted && s.account(p).connected) setState(() => _platforms.add(p));
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _platforms.contains(p) ? _platforms.remove(p) : _platforms.add(p));
  }

  Future<void> _boost() async {
    if (_platforms.isEmpty) {
      HapticFeedback.heavyImpact();
      Toast.show('Pick at least one platform', icon: PhosphorIconsFill.warningCircle, iconColor: AppColors.warm);
      return;
    }
    final s = context.read<AppState>();
    setState(() => _phase = _Phase.activating);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _phase = _Phase.done);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    s.boost(
      widget.upload,
      platforms: _platforms,
      budgetPerDay: _budget.round(),
      days: _days,
      audience: _audience,
    );
    final nav = Navigator.of(context, rootNavigator: true);
    nav.pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => BoostSuccessScreen(uploadId: widget.upload.id),
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)), child: child),
        ),
      ),
      (r) => r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = widget.upload;
    final (lo, hi) = _estimate;
    final busy = _phase != _Phase.idle;

    return Column(
      children: [
        const SheetHandle(),
        // ---------------- header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 12, 12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MediaView(u.media),
                      if (u.media.isVideo)
                        const Positioned(
                          left: 4,
                          bottom: 4,
                          child: Icon(PhosphorIconsFill.play, size: 12, color: Colors.white),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.title, style: AppText.headlineSm.w(FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                text: u.media.isVideo ? 'Video · ${Fmt.duration(u.media.durationSec ?? 0)}' : 'Photo',
                                style: AppText.caption.s(12),
                              ),
                              if (u.status == UploadStatus.live)
                                TextSpan(
                                  text: '  ·  Currently live',
                                  style: AppText.caption.s(12).w(FontWeight.w600).c(AppColors.primary),
                                ),
                            ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              CircleIconButton(
                icon: PhosphorIconsBold.x,
                bg: AppColors.surfaceLow,
                iconSize: 18,
                tooltip: 'Close',
                onTap: busy ? null : () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: AbsorbPointer(
            absorbing: busy,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              children: [
                // ---------------- placements
                Row(
                  children: [
                    Text('Where to show?', style: AppText.headlineSm.w(FontWeight.w700)),
                    const Spacer(),
                    Text('${_platforms.length} selected', style: AppText.labelSm.c(AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 12),
                for (final p in AdPlatform.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PlatformTile(
                      platform: p,
                      subtitle: s.account(p).connected ? (s.account(p).handle ?? 'Connected') : (s.isAdmin ? 'Not connected · set up in Integrations' : 'Not connected · ask your admin'),
                      connected: s.account(p).connected,
                      selected: _platforms.contains(p),
                      onTap: () => _toggle(p),
                    ),
                  ),
                const SizedBox(height: 14),
                // ---------------- budget
                Text('Budget per day', style: AppText.headlineSm.w(FontWeight.w700)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 120),
                            child: Text(
                              Fmt.inr(_budget),
                              key: ValueKey(_budget.round()),
                              style: AppText.display.s(36),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('/ day', style: AppText.labelMd.c(AppColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _BudgetHint(budget: _budget),
                      const SizedBox(height: 10),
                      Slider(
                        value: _budget,
                        min: _minBudget,
                        max: _maxBudget,
                        divisions: ((_maxBudget - _minBudget) / 100).round(),
                        onChanged: (v) {
                          if (v.round() != _budget.round()) HapticFeedback.selectionClick();
                          setState(() => _budget = v);
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Text(Fmt.inr(_minBudget), style: AppText.caption.w(FontWeight.w600)),
                            const Spacer(),
                            Text(Fmt.inr(_maxBudget), style: AppText.caption.w(FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          for (final v in const [500, 1000, 2000, 5000]) ...[
                            Expanded(
                              child: Pressable(
                                scale: 0.94,
                                onTap: () => setState(() => _budget = v.toDouble()),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _budget.round() == v ? AppColors.primary : AppColors.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                        color: _budget.round() == v ? AppColors.primary : AppColors.surfaceHigh),
                                  ),
                                  child: Text(
                                    Fmt.inrCompact(v),
                                    style: AppText.labelSm.c(_budget.round() == v ? Colors.white : AppColors.textPrimary),
                                  ),
                                ),
                              ),
                            ),
                            if (v != 5000) const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // ---------------- duration
                Text('How many days?', style: AppText.headlineSm.w(FontWeight.w700)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final d in _dayOptions) ...[
                      Expanded(
                        child: _DayChip(
                          days: d,
                          selected: _days == d,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _days = d);
                          },
                        ),
                      ),
                      if (d != _dayOptions.last) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                // ---------------- audience
                Text('Audience', style: AppText.headlineSm.w(FontWeight.w700)),
                const SizedBox(height: 12),
                Pressable(
                  scale: 0.98,
                  onTap: () => showActionSheet(
                    context,
                    title: 'Who should see this ad?',
                    actions: [
                      for (final a in audienceOptions)
                        SheetAction(
                          icon: a == _audience ? PhosphorIconsFill.checkCircle : PhosphorIconsDuotone.target,
                          label: a,
                          onTap: () => setState(() => _audience = a),
                        ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.surfaceHigh),
                    ),
                    child: Row(
                      children: [
                        const Icon(PhosphorIconsDuotone.target, size: 22, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_audience, style: AppText.bodyLg)),
                        const Icon(PhosphorIconsBold.caretUpDown, size: 16, color: AppColors.textPlaceholder),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // ---------------- summary
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFE9FBEF), Color(0xFFDDF5E6)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.primaryBright.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _platforms.isEmpty
                                  ? 'Select a platform to estimate'
                                  : 'Total ${Fmt.inr(_total)} · Est. $lo–$hi leads',
                              style: AppText.headlineSm.w(FontWeight.w700).c(AppColors.onPrimaryFixedVariant),
                            ),
                          ),
                          const Icon(PhosphorIconsBold.trendUp, color: AppColors.primary, size: 22),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(PhosphorIconsBold.checkCircle, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text('Leads automatically sync to CRM', style: AppText.labelMd.c(AppColors.onPrimaryFixedVariant)),
                        ],
                      ),
                      if (u.status == UploadStatus.live) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(PhosphorIconsBold.info, size: 16, color: AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text('Restarts the current run with these settings',
                                  style: AppText.caption.s(12)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // ---------------- CTA
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            boxShadow: [BoxShadow(color: Color(0x0F000000), blurRadius: 20, offset: Offset(0, -6))],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _phase == _Phase.done
                ? Container(
                    key: const ValueKey('done'),
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBright,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(PhosphorIconsFill.checkCircle, color: Colors.white, size: 22)
                            .animate()
                            .scale(begin: const Offset(0.4, 0.4), curve: Curves.easeOutBack, duration: 350.ms),
                        const SizedBox(width: 8),
                        Text('Boost Active!', style: AppText.bodyLg.w(FontWeight.w700).c(Colors.white).s(16)),
                      ],
                    ),
                  )
                : AppButton(
                    key: const ValueKey('cta'),
                    label: 'Boost Now',
                    emoji: '🚀',
                    height: 56,
                    loading: _phase == _Phase.activating,
                    loadingLabel: 'Activating Campaign...',
                    onPressed: _platforms.isEmpty ? null : _boost,
                  ),
          ),
        ),
      ],
    );
  }
}

class _PlatformTile extends StatelessWidget {
  const _PlatformTile({
    required this.platform,
    required this.subtitle,
    required this.connected,
    required this.selected,
    required this.onTap,
  });

  final AdPlatform platform;
  final String subtitle;
  final bool connected;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      haptic: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE7FAEC) : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.primary : AppColors.surfaceHigh, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            PlatformGlyph(platform, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(platform.label, style: AppText.headlineSm.w(FontWeight.w700).s(16)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: AppText.caption.s(12).c(connected ? AppColors.textSecondary : AppColors.cold)
                          .w(connected ? FontWeight.w400 : FontWeight.w600)),
                ],
              ),
            ),
            if (!connected)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppColors.coldTint, borderRadius: BorderRadius.circular(999)),
                child: Text(context.read<AppState>().isAdmin ? 'Connect' : 'Ask admin', style: AppText.labelSm.c(AppColors.coldText)),
              )
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? AppColors.primary : AppColors.surfaceHighest, width: 2),
                ),
                child: AnimatedScale(
                  scale: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: const Icon(PhosphorIconsBold.check, size: 15, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetHint extends StatelessWidget {
  const _BudgetHint({required this.budget});
  final double budget;

  @override
  Widget build(BuildContext context) {
    final (icon, text, color) = budget < 800
        ? (PhosphorIconsFill.info, 'Lower reach — fewer leads expected', AppColors.warmText)
        : budget <= 2000
            ? (PhosphorIconsFill.sparkle, 'Recommended for high intent buyers', AppColors.primary)
            : (PhosphorIconsFill.lightning, 'Maximum reach for faster lead flow', AppColors.coldText);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Row(
        key: ValueKey(text),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                style: AppText.caption.s(12).w(FontWeight.w500).c(color), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.days, required this.selected, required this.onTap});
  final int days;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      haptic: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.primary : AppColors.surfaceHigh),
          boxShadow: selected ? AppColors.shadowPrimary : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$days days',
                style: AppText.labelMd.w(selected ? FontWeight.w700 : FontWeight.w500).c(selected ? Colors.white : AppColors.textPrimary)),
            if (days == 7)
              Text('Popular',
                  style: AppText.caption.s(9.5).w(FontWeight.w700).c(selected ? Colors.white70 : AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
