import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/models/platform.dart';
import '../../data/models/upload.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/media_view.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import '../boost/boost_sheet.dart';
import '../media/media_preview_screen.dart';
import '../upload/upload_details_screen.dart';

class UploadCard extends StatelessWidget {
  const UploadCard({super.key, required this.upload, this.compact = false});
  final Upload upload;

  /// Home uses the compact card (no run-progress row) to stay uncluttered.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final u = upload;
    final leadCount = state.leadsFor(u.id).length;

    final subtitle = switch (u.status) {
      UploadStatus.draft => 'Edited ${Fmt.shortDate(u.updatedAt)} · Ready to publish',
      UploadStatus.paused => 'Paused · ${Fmt.inr(u.totalSpent)} spent so far',
      UploadStatus.ended => 'Campaign ended · ${Fmt.inr(u.totalSpent)} spent',
      UploadStatus.live => 'Uploaded ${Fmt.dayTime(u.createdAt).replaceFirst('Today', 'today').replaceFirst('Yesterday', 'yesterday')}',
    };

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppColors.shadowL1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---------------- media
          Pressable(
            scale: 0.99,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(fullscreenDialog: true, builder: (_) => MediaPreviewScreen(media: u.media, title: u.title)),
            ),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MediaView(u.media),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0x99000000), Color(0x00000000), Color(0x33000000)],
                        stops: [0, 0.5, 1],
                      ),
                    ),
                  ),
                  Positioned(top: 12, right: 12, child: UploadStatusBadge(u.status)),
                  if (u.media.isVideo)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(PhosphorIconsFill.play, size: 12, color: Colors.white),
                            const SizedBox(width: 5),
                            Text(Fmt.duration(u.media.durationSec ?? 0),
                                style: AppText.caption.w(FontWeight.w700).c(Colors.white).copyWith(letterSpacing: 0.6)),
                          ],
                        ),
                      ),
                    ),
                  if (!u.media.isVideo)
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(PhosphorIconsFill.image, size: 12, color: Colors.white),
                            const SizedBox(width: 5),
                            Text('Photo', style: AppText.caption.w(FontWeight.w700).c(Colors.white)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // ---------------- body
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.title,
                              style: AppText.headlineSm.w(FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 3),
                          Text(subtitle, style: AppText.caption.s(12)),
                        ],
                      ),
                    ),
                    CircleIconButton(
                      icon: PhosphorIconsBold.dotsThreeVertical,
                      iconSize: 20,
                      size: 36,
                      fg: AppColors.textSecondary,
                      tooltip: 'More options',
                      onTap: () => showUploadActions(context, u),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _InfoStrip(upload: u, leads: leadCount),
                      if (!compact && (u.status == UploadStatus.live || u.status == UploadStatus.paused)) ...[
                        const SizedBox(height: 10),
                        _RunProgress(upload: u),
                      ],
                      const SizedBox(height: 12),
                      _PrimaryAction(upload: u),
                    ],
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

class _InfoStrip extends StatelessWidget {
  const _InfoStrip({required this.upload, required this.leads});
  final Upload upload;
  final int leads;

  @override
  Widget build(BuildContext context) {
    final u = upload;
    final isDraft = u.status == UploadStatus.draft;
    return Pressable(
      scale: 0.98,
      onTap: leads == 0 ? null : () => context.read<AppState>().openLeadsFor(u.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            if (isDraft) ...[
              const Icon(PhosphorIconsRegular.slidersHorizontal, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(child: Text('Targeting pre-configured', style: AppText.labelMd)),
            ] else ...[
              PlatformStack(u.platforms, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(placementLabel(u.platforms),
                    style: AppText.labelMd, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
            if (leads > 0) ...[
              Text('$leads', style: AppText.headlineSm.w(FontWeight.w800).c(AppColors.primary)),
              const SizedBox(width: 4),
              Text('leads captured', style: AppText.caption.s(12)),
              const SizedBox(width: 2),
              const Icon(PhosphorIconsBold.caretRight, size: 12, color: AppColors.textPlaceholder),
            ] else
              Text('0 leads', style: AppText.caption.s(12).w(FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _RunProgress extends StatelessWidget {
  const _RunProgress({required this.upload});
  final Upload upload;

  @override
  Widget build(BuildContext context) {
    final u = upload;
    final paused = u.status == UploadStatus.paused;
    final progress = paused
        ? ((u.pausedSpend ?? 0) / u.budgetPerDay / u.days).clamp(0.0, 1.0)
        : u.progress.clamp(0.0, 1.0);
    final dayNum = paused ? ((u.pausedSpend ?? 0) / u.budgetPerDay).floor() + 1 : u.dayNumber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: 'Day ${dayNum.clamp(1, u.days)} of ${u.days}',
                    style: AppText.caption.w(FontWeight.w600).c(AppColors.textPrimary),
                  ),
                  TextSpan(text: '  ·  ${Fmt.inr(u.budgetPerDay)}/day', style: AppText.caption),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text('${Fmt.inrCompact(u.totalSpent)} spent', style: AppText.caption.w(FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 5,
              backgroundColor: AppColors.surfaceHigh,
              color: paused ? AppColors.warm : AppColors.primaryBright,
            ),
          ),
        ),
      ],
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.upload});
  final Upload upload;

  @override
  Widget build(BuildContext context) {
    final u = upload;
    final state = context.read<AppState>();
    return switch (u.status) {
      UploadStatus.paused => AppButton(
          label: 'Resume Campaign',
          icon: PhosphorIconsFill.play,
          height: 48,
          onPressed: () {
            state.resumeCampaign(u);
            Toast.show('${u.title} is live again');
          },
        ),
      UploadStatus.ended => AppButton(
          label: 'Relaunch Campaign',
          icon: PhosphorIconsBold.arrowCounterClockwise,
          height: 48,
          variant: ButtonVariant.secondary,
          onPressed: () => BoostSheet.show(context, u),
        ),
      _ => AppButton(
          label: 'Boost Campaign',
          icon: PhosphorIconsFill.rocketLaunch,
          height: 48,
          onPressed: () => BoostSheet.show(context, u),
        ),
    };
  }
}

/// More-options sheet for an upload.
void showUploadActions(BuildContext context, Upload u) {
  final state = context.read<AppState>();
  final leads = state.leadsFor(u.id).length;
  showActionSheet(
    context,
    title: u.title,
    actions: [
      if (leads > 0)
        SheetAction(
          icon: PhosphorIconsDuotone.usersThree,
          label: 'View leads',
          subtitle: '$leads leads from this ad',
          onTap: () {
            Navigator.of(context).popUntil((r) => r.isFirst);
            state.openLeadsFor(u.id);
          },
        ),
      SheetAction(
        icon: PhosphorIconsDuotone.notePencil,
        label: 'Edit details',
        subtitle: 'Title, caption, tags & media',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => UploadDetailsScreen(existing: u)),
        ),
      ),
      if (u.status == UploadStatus.live)
        SheetAction(
          icon: PhosphorIconsDuotone.pause,
          label: 'Pause campaign',
          subtitle: 'Stops spend, keeps your settings',
          onTap: () {
            state.pauseCampaign(u);
            Toast.show('Campaign paused', icon: PhosphorIconsFill.pauseCircle, iconColor: AppColors.warm);
          },
        ),
      if (u.status == UploadStatus.paused)
        SheetAction(
          icon: PhosphorIconsDuotone.play,
          label: 'Resume campaign',
          onTap: () {
            state.resumeCampaign(u);
            Toast.show('${u.title} is live again');
          },
        ),
      if (u.status == UploadStatus.live || u.status == UploadStatus.paused)
        SheetAction(
          icon: PhosphorIconsDuotone.stopCircle,
          label: 'End campaign',
          subtitle: 'Stop now — leads stay in your CRM',
          destructive: true,
          onTap: () async {
            final ok = await confirmDialog(
              context,
              title: 'End this campaign?',
              message: 'Ads stop running immediately. You can relaunch it any time.',
              confirm: 'End now',
              destructive: true,
            );
            if (ok) {
              state.endCampaign(u);
              Toast.show('Campaign ended');
            }
          },
        ),
      SheetAction(
        icon: PhosphorIconsDuotone.copy,
        label: 'Duplicate',
        subtitle: 'Creates a new draft with the same setup',
        onTap: () {
          state.duplicateUpload(u);
          Toast.show('Draft duplicated');
        },
      ),
      SheetAction(
        icon: PhosphorIconsDuotone.trash,
        label: 'Delete upload',
        destructive: true,
        onTap: () async {
          final ok = await confirmDialog(
            context,
            title: 'Delete "${u.title}"?',
            message: u.status == UploadStatus.live
                ? 'This ad is live. Deleting stops the campaign. Captured leads are kept.'
                : 'Captured leads are kept in your CRM.',
            confirm: 'Delete',
            destructive: true,
            icon: PhosphorIconsDuotone.trash,
          );
          if (ok) {
            final undo = state.deleteUpload(u);
            Toast.show('Upload deleted', icon: PhosphorIconsFill.trash, iconColor: AppColors.hot, actionLabel: 'Undo', onAction: undo);
          }
        },
      ),
    ],
  );
}
