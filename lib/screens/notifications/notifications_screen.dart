import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/models/app_notification.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../leads/lead_details_screen.dart';
import '../upload/upload_details_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = s.notifications;
    final now = DateTime.now();
    final today = items.where((n) => Fmt.isToday(n.at)).toList();
    final earlier = items.where((n) => !Fmt.isToday(n.at)).toList();

    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(icon: PhosphorIconsBold.caretLeft, onTap: () => Navigator.pop(context)),
        title: const Text('Notifications'),
        actions: [
          if (items.isNotEmpty)
            CircleIconButton(
              icon: PhosphorIconsBold.dotsThreeVertical,
              onTap: () => showActionSheet(
                context,
                actions: [
                  SheetAction(
                    icon: PhosphorIconsDuotone.checks,
                    label: 'Mark all as read',
                    onTap: s.markAllNotificationsRead,
                  ),
                  SheetAction(
                    icon: PhosphorIconsDuotone.trash,
                    label: 'Clear all',
                    destructive: true,
                    onTap: () async {
                      final ok = await confirmDialog(context,
                          title: 'Clear notifications?',
                          message: 'This removes all notifications. Leads and campaigns are not affected.',
                          confirm: 'Clear',
                          destructive: true);
                      if (ok) s.clearNotifications();
                    },
                  ),
                ],
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: EmptyState(
                icon: PhosphorIconsDuotone.bellSimpleSlash,
                title: 'You\'re all caught up',
                message: 'New leads and campaign updates will show up here.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                if (s.unreadNotifications > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Text('${s.unreadNotifications} unread', style: AppText.labelMd.c(AppColors.textSecondary)),
                        const Spacer(),
                        Pressable(
                          onTap: s.markAllNotificationsRead,
                          child: Text('Mark all read', style: AppText.labelMd.w(FontWeight.w600).c(AppColors.primary)),
                        ),
                      ],
                    ),
                  ),
                if (today.isNotEmpty) ...[
                  _GroupLabel('Today'),
                  for (final (i, n) in today.indexed) _Tile(n: n, now: now, index: i),
                ],
                if (earlier.isNotEmpty) ...[
                  _GroupLabel('Earlier'),
                  for (final (i, n) in earlier.indexed) _Tile(n: n, now: now, index: i + today.length),
                ],
              ],
            ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
        child: Text(text.toUpperCase(), style: AppText.overline),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.n, required this.now, required this.index});
  final AppNotification n;
  final DateTime now;
  final int index;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final (icon, color) = switch (n.kind) {
      NotificationKind.lead => (PhosphorIconsFill.userCirclePlus, AppColors.primary),
      NotificationKind.campaign => (PhosphorIconsFill.rocketLaunch, AppColors.cold),
      NotificationKind.system => (PhosphorIconsFill.sparkle, AppColors.warm),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        color: n.read ? AppColors.surface : const Color(0xFFF3FBF6),
        onTap: () {
          s.markNotificationRead(n);
          _open(context, s);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(n.title,
                            style: AppText.labelMd.w(n.read ? FontWeight.w600 : FontWeight.w700).s(14)),
                      ),
                      Text(Fmt.timeAgo(n.at, now: now), style: AppText.caption),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(n.body, style: AppText.labelMd.c(AppColors.textSecondary)),
                ],
              ),
            ),
            if (!n.read) ...[
              const SizedBox(width: 8),
              Container(
                margin: const EdgeInsets.only(top: 6),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: AppColors.primaryBright, shape: BoxShape.circle),
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(delay: (index.clamp(0, 8) * 40).ms, duration: 300.ms).slideX(begin: 0.04);
  }

  void _open(BuildContext context, AppState s) {
    final id = n.refId;
    if (id == null) return;
    if (s.leadById(id) != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeadDetailsScreen(leadId: id)));
      return;
    }
    final u = s.uploadById(id);
    if (u != null) {
      if (s.leadsFor(u.id).isNotEmpty) {
        s.openLeadsFor(u.id);
        Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => UploadDetailsScreen(existing: u)));
      }
    }
  }
}
