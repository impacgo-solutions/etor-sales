import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/contact.dart';
import '../../core/utils/format.dart';
import '../../data/models/lead.dart';
import '../../data/models/platform.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import 'lead_form_screen.dart';

class LeadDetailsScreen extends StatefulWidget {
  const LeadDetailsScreen({super.key, required this.leadId});
  final String leadId;

  @override
  State<LeadDetailsScreen> createState() => _LeadDetailsScreenState();
}

class _LeadDetailsScreenState extends State<LeadDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = context.read<AppState>();
      final l = s.leadById(widget.leadId);
      if (l != null) s.markLeadSeen(l);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final lead = s.leadById(widget.leadId);
    if (lead == null) {
      return Scaffold(
        appBar: AppBar(leading: CircleIconButton(icon: PhosphorIconsBold.caretLeft, onTap: () => Navigator.pop(context))),
        body: const Center(
          child: EmptyState(
            icon: PhosphorIconsDuotone.userMinus,
            title: 'Lead not found',
            message: 'This lead may have been deleted.',
          ),
        ),
      );
    }
    final ad = s.uploadById(lead.uploadId);
    final source = ad?.title ?? lead.sourceTitle;

    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(
          icon: PhosphorIconsBold.caretLeft,
          tooltip: 'Back',
          onTap: () => Navigator.pop(context),
        ),
        centerTitle: false,
        titleSpacing: 0,
        title: const Text('Lead Details'),
        actions: [
          CircleIconButton(
            icon: PhosphorIconsBold.dotsThreeVertical,
            tooltip: 'More',
            onTap: () => _more(context, s, lead),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          // ---------------- identity
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Hero(tag: 'lead-avatar-${lead.id}', child: InitialsAvatar(lead.name, size: 64, gradient: true)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lead.name, style: AppText.headlineMd.w(FontWeight.w700)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(PhosphorIconsBold.clock, size: 14, color: AppColors.primary),
                          const SizedBox(width: 5),
                          Text('Received ${Fmt.timeAgo(lead.createdAt).toLowerCase()}',
                              style: AppText.labelMd.c(AppColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(children: [StatusPill(lead.status, large: true)]),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05),
          const SizedBox(height: 16),

          // ---------------- details
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Column(
              children: [
                _Row(
                  label: 'Phone',
                  trailing: Pressable(
                    onTap: () => Contact.copyPhone(lead),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(Fmt.phone(lead.phone), style: AppText.bodyLg.w(FontWeight.w700).c(AppColors.primary)),
                        const SizedBox(width: 6),
                        const Icon(PhosphorIconsRegular.copy, size: 16, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                _Row(
                  label: 'Budget',
                  trailing: lead.budget.isEmpty
                      ? _missing()
                      : Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryFixed.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(lead.budget, style: AppText.labelMd.w(FontWeight.w700).c(AppColors.onPrimaryFixedVariant)),
                        ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Preference', style: AppText.bodyMd.c(AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        child: lead.preference.isEmpty ? _missing() : Text(lead.preference, style: AppText.bodyMd),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                _Row(
                  label: 'Location',
                  trailing: lead.location.isEmpty
                      ? _missing()
                      : Text(lead.location,
                          style: AppText.bodyMd, textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 60.ms, duration: 300.ms).slideY(begin: 0.05),
          const SizedBox(height: 14),

          // ---------------- source
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                const Icon(PhosphorIconsFill.megaphone, size: 17, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'From: ', style: AppText.labelMd.c(AppColors.textSecondary)),
                      TextSpan(
                        text: source == null ? 'Added manually' : '$source · ${lead.platform.label}',
                        style: AppText.labelMd.w(FontWeight.w600),
                      ),
                    ]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(Fmt.dayTime(lead.createdAt), style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // ---------------- pipeline stage
          Text('Pipeline stage', style: AppText.headlineSm.w(FontWeight.w700)),
          const SizedBox(height: 4),
          Text(lead.status.description, style: AppText.labelMd.c(AppColors.textSecondary)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final st in LeadStatus.values)
                _StageChip(
                  status: st,
                  selected: lead.status == st,
                  onTap: () {
                    s.setLeadStatus(lead, st);
                    if (st == LeadStatus.booked) {
                      Toast.show('🎉 Marked as booked — great work!');
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 26),

          // ---------------- activity
          Row(
            children: [
              Text('Activity', style: AppText.headlineSm.w(FontWeight.w700)),
              const Spacer(),
              AppButton(
                label: 'Add note',
                icon: PhosphorIconsBold.notePencil,
                variant: ButtonVariant.secondary,
                height: 36,
                expand: false,
                onPressed: () async {
                  final text = await promptText(context,
                      title: 'Add a note', hint: 'e.g. Wants a site visit on Sunday', maxLines: 4, maxLength: 300);
                  if (text != null && text.isNotEmpty) {
                    s.addNote(lead, text);
                    Toast.show('Note added');
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Column(
              children: [
                for (final (i, a) in lead.activity.reversed.indexed)
                  _ActivityTile(
                    activity: a,
                    last: i == lead.activity.length - 1,
                    onLongPress: a.type == ActivityType.note
                        ? () async {
                            final ok = await confirmDialog(context,
                                title: 'Delete note?', message: a.text ?? '', confirm: 'Delete', destructive: true);
                            if (ok) s.deleteActivity(lead, a);
                          }
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          boxShadow: [BoxShadow(color: Color(0x0F000000), blurRadius: 24, offset: Offset(0, -4))],
        ),
        child: Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Call',
                icon: PhosphorIconsFill.phone,
                variant: ButtonVariant.outline,
                onPressed: () => Contact.call(s, lead),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'WhatsApp',
                icon: PhosphorIconsFill.whatsappLogo,
                variant: ButtonVariant.whatsapp,
                onPressed: () => Contact.whatsapp(s, lead),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _missing() => Text('Not shared', style: AppText.bodyMd.c(AppColors.textPlaceholder));

  void _more(BuildContext context, AppState s, Lead lead) {
    showActionSheet(
      context,
      title: lead.name,
      actions: [
        SheetAction(
          icon: PhosphorIconsDuotone.pencilSimple,
          label: 'Edit lead',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => LeadFormScreen(existing: lead)),
          ),
        ),
        SheetAction(
          icon: PhosphorIconsDuotone.copy,
          label: 'Copy phone number',
          onTap: () => Contact.copyPhone(lead),
        ),
        SheetAction(
          icon: PhosphorIconsDuotone.trash,
          label: 'Delete lead',
          destructive: true,
          onTap: () async {
            final ok = await confirmDialog(
              context,
              title: 'Delete ${lead.name}?',
              message: 'This removes the lead and its activity history from your pipeline.',
              confirm: 'Delete',
              destructive: true,
              icon: PhosphorIconsDuotone.trash,
            );
            if (ok && context.mounted) {
              Navigator.pop(context);
              final undo = s.deleteLead(lead);
              Toast.show('Lead deleted', icon: PhosphorIconsFill.trash, iconColor: AppColors.hot, actionLabel: 'Undo', onAction: undo);
            }
          },
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.trailing});
  final String label;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Text(label, style: AppText.bodyMd.c(AppColors.textSecondary)),
          const SizedBox(width: 24),
          Expanded(child: Align(alignment: Alignment.centerRight, child: trailing)),
        ],
      ),
    );
  }
}

class _StageChip extends StatelessWidget {
  const _StageChip({required this.status, required this.selected, required this.onTap});
  final LeadStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? status.bg : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? status.fg.withValues(alpha: 0.6) : AppColors.surfaceHigh, width: selected ? 1.5 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: selected
                  ? Padding(
                      key: const ValueKey(1),
                      padding: const EdgeInsets.only(right: 5),
                      child: Icon(PhosphorIconsBold.check, size: 14, color: status.fg),
                    )
                  : const SizedBox(key: ValueKey(0)),
            ),
            Text(status.label,
                style: AppText.labelMd.w(selected ? FontWeight.w700 : FontWeight.w500).c(selected ? status.fg : AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity, required this.last, this.onLongPress});
  final LeadActivity activity;
  final bool last;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final a = activity;
    final (icon, color, title) = switch (a.type) {
      ActivityType.created => (PhosphorIconsFill.sparkle, AppColors.primaryBright, 'Lead captured'),
      ActivityType.called => (PhosphorIconsFill.phoneCall, AppColors.primary, 'Called'),
      ActivityType.whatsapp => (PhosphorIconsFill.whatsappLogo, AppColors.whatsappDeep, 'WhatsApp message'),
      ActivityType.note => (PhosphorIconsFill.notePencil, AppColors.warm, 'Note'),
      ActivityType.status => (PhosphorIconsFill.flag, AppColors.cold, 'Stage changed'),
      ActivityType.edited => (PhosphorIconsFill.pencilSimple, AppColors.textSecondary, 'Details edited'),
    };
    return Pressable(
      onLongPress: onLongPress,
      scale: 1,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(icon, size: 15, color: color),
                ),
                if (!last) Expanded(child: Container(width: 2, color: AppColors.surfaceHigh)),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16, top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(title, style: AppText.labelMd.w(FontWeight.w600))),
                        Text(Fmt.timeAgo(a.at), style: AppText.caption),
                      ],
                    ),
                    if (a.text != null && a.text!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(a.text!, style: AppText.labelMd.c(AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
