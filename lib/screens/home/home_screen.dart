import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/models/lead.dart';
import '../../data/models/upload.dart';
import '../../state/app_state.dart';
import '../../widgets/brand_top_bar.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/media_view.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../upload/upload_screen.dart';
import '../uploads/all_uploads_screen.dart';
import 'upload_card.dart';

/// Home — deliberately calm: greeting, one summary card, one action, two ads.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _maxShown = 2;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final top = MediaQuery.of(context).padding.top + 60;
    final uploads = state.sortedUploads;
    final active = uploads.where((u) => u.status != UploadStatus.ended).toList();
    final shown = (active.isEmpty ? uploads : active).take(_maxShown).toList();
    final waiting = state.statusCounts[LeadStatus.newLead] ?? 0;

    void openAll() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AllUploadsScreen()));

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const BrandTopBar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        edgeOffset: top,
        onRefresh: () async {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          state.markAllLeadsSeen();
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, top + 20, 16, 130),
          children: [
            _Greeting(name: Fmt.firstName(state.profile.name)),
            const SizedBox(height: 20),
            const _SummaryCard(),
            if (waiting > 0) ...[
              const SizedBox(height: 12),
              _WaitingBanner(count: waiting),
            ],
            const SizedBox(height: 30),
            SectionHeader(
              'My Uploads',
              count: uploads.isEmpty ? null : uploads.length,
              action: uploads.length > _maxShown ? 'See all' : null,
              onAction: openAll,
            ),
            const SizedBox(height: 14),
            if (uploads.isEmpty)
              AppCard(
                child: EmptyState(
                  icon: PhosphorIconsDuotone.videoCamera,
                  title: 'No uploads yet',
                  message: 'Upload a plot tour video or photo and boost it to start getting buyer leads.',
                  action: AppButton(
                    label: 'Upload your first ad',
                    icon: PhosphorIconsBold.plus,
                    expand: false,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(fullscreenDialog: true, builder: (_) => const UploadScreen()),
                    ),
                  ),
                ),
              )
            else
              for (var i = 0; i < shown.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: UploadCard(key: ValueKey(shown[i].id), upload: shown[i], compact: true)
                      .animate()
                      .fadeIn(delay: (100 + i * 80).ms, duration: 400.ms)
                      .slideY(begin: 0.05, curve: Curves.easeOutCubic),
                ),
          ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(child: Text('Hi, $name', style: AppText.headlineLg.s(28), overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            const Text('👋', style: TextStyle(fontSize: 26))
                .animate(onPlay: (c) => c.repeat(period: 3.seconds))
                .rotate(begin: -0.04, end: 0.06, duration: 300.ms, alignment: Alignment.bottomRight)
                .then()
                .rotate(begin: 0.06, end: -0.04, duration: 300.ms, alignment: Alignment.bottomRight),
          ],
        ),
        const SizedBox(height: 4),
        Text("Let's get more leads today", style: AppText.bodyMd.c(AppColors.textSecondary)),
      ],
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.1);
  }
}

/// One card, three numbers — Live ads · Leads · Spent.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget divider() => Container(width: 1, height: 44, color: AppColors.surfaceHigh);
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: _Metric(
              label: 'Live ads',
              value: s.liveUploads.length.toDouble(),
              format: (v) => v.round().toString(),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AllUploadsScreen(initial: UploadStatus.live)),
              ),
            ),
          ),
          divider(),
          Expanded(
            child: _Metric(
              label: 'Leads',
              value: s.totalLeads.toDouble(),
              format: (v) => v.round().toString(),
              badge: s.leadsToday > 0 ? '+${s.leadsToday} today' : null,
              onTap: () => s.openLeadsFor(null),
            ),
          ),
          divider(),
          Expanded(
            child: _Metric(
              label: 'Spent',
              value: s.totalSpent,
              format: Fmt.inrCompact,
              onTap: () => _showSpendBreakdown(context),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 60.ms, duration: 400.ms).slideY(begin: 0.06);
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.format, this.badge, this.onTap});
  final String label;
  final double value;
  final String Function(double) format;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.95,
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(format(v), style: AppText.headlineLg.w(FontWeight.w800).s(26)),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: AppText.labelMd.c(AppColors.textSecondary)),
          const SizedBox(height: 4),
          SizedBox(
            height: 18,
            child: badge == null
                ? null
                : Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(999)),
                    child: Text(badge!, style: AppText.caption.s(10.5).w(FontWeight.w700).c(AppColors.primary)),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Slim, single-line nudge to call uncontacted leads.
class _WaitingBanner extends StatelessWidget {
  const _WaitingBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Pressable(
      onTap: () => s.openLeadsWithStatus(LeadStatus.newLead),
      scale: 0.98,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryBright.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
              child: const Icon(PhosphorIconsFill.phoneCall, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: '$count new ${count == 1 ? 'lead' : 'leads'}',
                    style: AppText.bodyLg.w(FontWeight.w700).c(AppColors.onPrimaryFixedVariant),
                  ),
                  TextSpan(text: ' waiting for a call', style: AppText.bodyMd.c(AppColors.onPrimaryFixedVariant)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(PhosphorIconsBold.caretRight, size: 16, color: AppColors.primary),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 120.ms, duration: 400.ms);
  }
}

void _showSpendBreakdown(BuildContext context) {
  final s = context.read<AppState>();
  final items = [...s.uploads.where((u) => u.totalSpent > 0)]..sort((a, b) => b.totalSpent.compareTo(a.totalSpent));
  showAppSheet(
    context,
    builder: (ctx) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetHandle(),
              const SizedBox(height: 8),
              Text('Spend breakdown', style: AppText.headlineMd),
              const SizedBox(height: 4),
              Text('${Fmt.inr(s.totalSpent)} total · ${Fmt.inr(s.costPerLead)} per lead',
                  style: AppText.labelMd.c(AppColors.textSecondary)),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const EmptyState(
                  icon: PhosphorIconsDuotone.wallet,
                  title: 'No spend yet',
                  message: 'Boost an upload to start your first campaign.',
                ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final u = items[i];
                    final leads = s.leadsFor(u.id).length;
                    final share = s.totalSpent == 0 ? 0.0 : u.totalSpent / s.totalSpent;
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.canvas, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(width: 52, height: 52, child: MediaView(u.media)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(u.title,
                                          style: AppText.labelMd.w(FontWeight.w600),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                    ),
                                    Text(Fmt.inr(u.totalSpent), style: AppText.labelMd.w(FontWeight.w700)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: LinearProgressIndicator(
                                    value: share,
                                    minHeight: 5,
                                    backgroundColor: AppColors.surfaceHigh,
                                    color: AppColors.primaryBright,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$leads leads · ${leads == 0 ? '—' : Fmt.inr(u.totalSpent / leads)} per lead · ${u.status.label}',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
