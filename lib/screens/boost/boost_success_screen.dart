import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/models/platform.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';

class BoostSuccessScreen extends StatefulWidget {
  const BoostSuccessScreen({super.key, required this.uploadId});
  final String uploadId;

  @override
  State<BoostSuccessScreen> createState() => _BoostSuccessScreenState();
}

class _BoostSuccessScreenState extends State<BoostSuccessScreen> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
  }

  void _home(AppState s) {
    s.setTab(0);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.uploadById(widget.uploadId);
    final platforms = AdPlatform.values.where((p) => u?.platforms.contains(p) ?? false).toList();
    final names = platforms.map((p) => p.label).toList();
    final running = names.isEmpty
        ? 'Your campaign is running.'
        : 'Running on ${names.length == 1 ? names.first : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}'}.';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _home(s);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              const SizedBox(height: 230, child: _Celebration()),
              const SizedBox(height: 8),
              Text('Your ad is live!', style: AppText.display, textAlign: TextAlign.center)
                  .animate()
                  .fadeIn(delay: 350.ms, duration: 400.ms)
                  .slideY(begin: 0.3, curve: Curves.easeOutCubic),
              const SizedBox(height: 10),
              Text(
                '$running\nNew leads will appear in Sales → Leads.',
                style: AppText.bodyMd.c(AppColors.textSecondary).copyWith(height: 1.55),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 480.ms, duration: 400.ms),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final p in platforms)
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: AppColors.shadowL1,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PlatformGlyph(p, size: 24),
                          const SizedBox(width: 8),
                          Text(p.label, style: AppText.labelMd.w(FontWeight.w600)),
                        ],
                      ),
                    ),
                ],
              ).animate().fadeIn(delay: 560.ms).scale(begin: const Offset(0.9, 0.9)),
              const SizedBox(height: 26),
              if (u != null)
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(14)),
                            child: const Icon(PhosphorIconsDuotone.megaphone, color: AppColors.primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Campaign Overview', style: AppText.labelMd.c(AppColors.textSecondary)),
                              Text('Active Deployment', style: AppText.headlineSm.w(FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _Line(
                        icon: PhosphorIconsDuotone.money,
                        label: 'Budget & Schedule',
                        value: '${Fmt.inr(u.budgetPerDay)}/day · ${u.days} days (${Fmt.inr(u.totalBudget)} total)',
                      ),
                      _Line(icon: PhosphorIconsDuotone.target, label: 'Audience Targeting', value: u.audience),
                      _Line(
                        icon: PhosphorIconsDuotone.chartLineUp,
                        label: 'Pipeline Influx',
                        value: 'Live tracking: Sales → Leads CRM',
                        last: true,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 650.ms, duration: 400.ms).slideY(begin: 0.1),
              const SizedBox(height: 26),
              AppButton(
                label: 'View Leads',
                trailingIcon: PhosphorIconsBold.arrowRight,
                height: 56,
                onPressed: () {
                  s.openLeadsFor(widget.uploadId);
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Back to Home',
                variant: ButtonVariant.neutral,
                height: 56,
                onPressed: () => _home(s),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.label, required this.value, this.last = false});
  final IconData icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.labelSm.w(FontWeight.w600).c(AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(value, style: AppText.bodyMd),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Glowing check badge with orbiting confetti.
class _Celebration extends StatelessWidget {
  const _Celebration();

  static const _confetti = [
    (Offset(-0.5, -0.62), Color(0xFF3E8E5E), 18.0, true),
    (Offset(-0.03, -0.55), Color(0xFFE5C33A), 10.0, false),
    (Offset(0.43, -0.48), Color(0xFFE5B83A), 16.0, true),
    (Offset(-0.7, -0.05), Color(0xFF108A44), 14.0, true),
    (Offset(0.55, 0.3), Color(0xFF34C77B), 16.0, true),
    (Offset(-0.38, 0.45), Color(0xFFE85A6B), 10.0, false),
    (Offset(0.3, 0.58), Color(0xFF4F9DE8), 13.0, true),
    (Offset(0.72, -0.15), Color(0xFF8B5CF6), 9.0, false),
    (Offset(-0.15, 0.68), Color(0xFFF59E0B), 9.0, true),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cx = c.maxWidth / 2;
        final cy = c.maxHeight / 2;
        final r = min(c.maxWidth, c.maxHeight) / 2;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // glow
            Positioned(
              left: cx - r,
              top: cy - r,
              child: Container(
                width: r * 2,
                height: r * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [AppColors.primaryFixed.withValues(alpha: 0.45), AppColors.canvas.withValues(alpha: 0)],
                  ),
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                    begin: const Offset(0.9, 0.9),
                    end: const Offset(1.05, 1.05),
                    duration: 1800.ms,
                    curve: Curves.easeInOut,
                  ),
            ),
            for (final (i, (o, color, size, round)) in _confetti.indexed)
              Positioned(
                left: cx + o.dx * r * 1.4 - size / 2,
                top: cy + o.dy * r * 1.25 - size / 2,
                child: Transform.rotate(
                  angle: round ? 0 : 0.7,
                  child: Container(
                    width: round ? size : size * 0.55,
                    height: size,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(size),
                    ),
                  ),
                )
                    .animate(delay: (150 + i * 40).ms)
                    .fadeIn(duration: 300.ms)
                    .move(begin: Offset(-o.dx * 60, -o.dy * 60), curve: Curves.easeOutBack, duration: 700.ms)
                    .then()
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(begin: 0, end: i.isEven ? -6 : 6, duration: (1400 + i * 120).ms, curve: Curves.easeInOut),
              ),
            Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD6E8DC),
                  boxShadow: [
                    BoxShadow(color: AppColors.primaryBright.withValues(alpha: 0.25), blurRadius: 40, spreadRadius: 4),
                  ],
                ),
                child: const Icon(PhosphorIconsBold.checkCircle, size: 60, color: AppColors.primary),
              )
                  .animate()
                  .scale(begin: const Offset(0.3, 0.3), duration: 600.ms, curve: Curves.elasticOut)
                  .fadeIn(duration: 250.ms),
            ),
          ],
        );
      },
    );
  }
}
