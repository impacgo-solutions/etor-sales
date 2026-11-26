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
import '../../widgets/brand_top_bar.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import 'lead_details_screen.dart';
import 'lead_form_screen.dart';

/// Leads — clean pipeline: title, search, one row of stage chips, simple cards.
/// Platform filter and sorting live behind the filter button.
class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key});

  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  AdPlatform? _platform;
  LeadSort _sort = LeadSort.newest;
  int _visible = 30;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() => _visible = 30));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _sheetFiltersActive => _platform != null || _sort != LeadSort.newest;

  void _clearFilters(AppState s) {
    _search.clear();
    setState(() {
      _platform = null;
      _sort = LeadSort.newest;
    });
    s.clearLeadsFilter();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final top = MediaQuery.of(context).padding.top + 60;
    final results = s.queryLeads(
      query: _search.text,
      platform: _platform,
      statuses: s.leadStatusFilter,
      uploadId: s.leadsUploadFilter,
      sort: _sort,
    );
    final adFilter = s.uploadById(s.leadsUploadFilter);
    final shown = results.take(_visible).toList();
    final anyFilter = _sheetFiltersActive || s.leadStatusFilter.isNotEmpty || _search.text.isNotEmpty || adFilter != null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const BrandTopBar(),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 600 && _visible < results.length) {
              setState(() => _visible += 30);
            }
            return false;
          },
          child: RefreshIndicator(
            color: AppColors.primary,
            edgeOffset: top,
            onRefresh: () async {
              await Future<void>.delayed(const Duration(milliseconds: 600));
              s.markAllLeadsSeen();
              Toast.show('Leads are up to date');
            },
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, top + 20, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      _Header(
                        subtitle: anyFilter
                            ? 'Showing ${results.length} of ${s.totalLeads}'
                            : '${s.totalLeads} buyers in your pipeline',
                        onAdd: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LeadFormScreen()),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _SearchField(
                        controller: _search,
                        focus: _focus,
                        filtersActive: _sheetFiltersActive,
                        onFilter: () => _openFilterSheet(context, s),
                      ),
                    ],
                  ),
                ),
                SliverToBoxAdapter(child: _StageChips(state: s)),
                if (adFilter != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _ActiveFilter(
                          icon: PhosphorIconsFill.megaphone,
                          label: adFilter.title,
                          onClear: () => s.openLeadsFor(null),
                        ),
                      ),
                    ),
                  ),
                if (results.isEmpty)
                  SliverToBoxAdapter(
                    child: EmptyState(
                      icon: PhosphorIconsDuotone.userFocus,
                      title: s.totalLeads == 0 ? 'No leads yet' : 'No matching leads',
                      message: s.totalLeads == 0
                          ? 'Boost an upload and buyer enquiries will land here automatically.'
                          : 'Try another name or number, or clear the filters.',
                      action: anyFilter
                          ? AppButton(
                              label: 'Clear filters',
                              variant: ButtonVariant.secondary,
                              expand: false,
                              height: 44,
                              onPressed: () => _clearFilters(s),
                            )
                          : null,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
                    sliver: SliverList.separated(
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final card = LeadCard(key: ValueKey(shown[i].id), lead: shown[i]);
                        return i < 8
                            ? card.animate().fadeIn(delay: (i * 40).ms, duration: 300.ms).slideY(begin: 0.05)
                            : card;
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

  String _sortLabel(LeadSort s) => switch (s) {
        LeadSort.newest => 'Newest first',
        LeadSort.oldest => 'Oldest first',
        LeadSort.name => 'Name (A–Z)',
        LeadSort.status => 'Pipeline stage',
      };

  void _openFilterSheet(BuildContext context, AppState s) {
    var platform = _platform;
    var sort = _sort;
    showAppSheet(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetHandle(),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text('Filter & sort', style: AppText.headlineMd),
                    const Spacer(),
                    Pressable(
                      onTap: () => setSheet(() {
                        platform = null;
                        sort = LeadSort.newest;
                      }),
                      child: Text('Reset', style: AppText.labelMd.w(FontWeight.w600).c(AppColors.error)),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const FieldLabel('Source'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PillChip(
                      label: 'All sources',
                      height: 38,
                      tonal: true,
                      selected: platform == null,
                      onTap: () => setSheet(() => platform = null),
                    ),
                    for (final p in AdPlatform.values)
                      if (s.countByPlatform(p) > 0)
                        PillChip(
                          label: '${p.label} · ${s.countByPlatform(p)}',
                          dot: p.dot,
                          height: 38,
                          tonal: true,
                          selected: platform == p,
                          onTap: () => setSheet(() => platform = p),
                        ),
                  ],
                ),
                const SizedBox(height: 20),
                const FieldLabel('Sort by'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final so in LeadSort.values)
                      PillChip(
                        label: _sortLabel(so),
                        height: 38,
                        tonal: true,
                        selected: sort == so,
                        onTap: () => setSheet(() => sort = so),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Show results',
                  onPressed: () {
                    setState(() {
                      _platform = platform;
                      _sort = sort;
                      _visible = 30;
                    });
                    Navigator.pop(ctx);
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

class _Header extends StatelessWidget {
  const _Header({required this.subtitle, required this.onAdd});
  final String subtitle;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Leads', style: AppText.headlineLg.s(28)),
              const SizedBox(height: 2),
              Text(subtitle, style: AppText.labelMd.c(AppColors.textSecondary)),
            ],
          ),
        ),
        Pressable(
          onTap: onAdd,
          scale: 0.92,
          child: Semantics(
            label: 'Add lead',
            button: true,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(999)),
              child: Row(
                children: [
                  const Icon(PhosphorIconsBold.plus, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text('Add', style: AppText.labelMd.w(FontWeight.w700).c(AppColors.primary)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focus,
    required this.onFilter,
    required this.filtersActive,
  });
  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onFilter;
  final bool filtersActive;

  @override
  Widget build(BuildContext context) {
    final focused = focus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: focused ? AppColors.primaryBright : AppColors.surfaceHigh, width: focused ? 2 : 1),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(PhosphorIconsBold.magnifyingGlass,
              size: 19, color: focused ? AppColors.primary : AppColors.textPlaceholder),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focus,
              textInputAction: TextInputAction.search,
              style: AppText.bodyMd,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Search name or phone',
                hintStyle: AppText.bodyMd.c(AppColors.textPlaceholder),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            CircleIconButton(
              icon: PhosphorIconsFill.xCircle,
              size: 36,
              iconSize: 19,
              fg: AppColors.textPlaceholder,
              onTap: controller.clear,
            ),
          CircleIconButton(
            icon: PhosphorIconsBold.slidersHorizontal,
            size: 44,
            iconSize: 19,
            badge: filtersActive,
            fg: filtersActive ? AppColors.primary : AppColors.textSecondary,
            tooltip: 'Filter & sort',
            onTap: onFilter,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Single row of stage chips: All · New · Hot · Warm · Cold · Booked · Lost.
class _StageChips extends StatelessWidget {
  const _StageChips({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final counts = state.statusCounts;
    final active = state.leadStatusFilter;
    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        children: [
          _chip(label: 'All', count: state.totalLeads, selected: active.isEmpty, onTap: () => state.setLeadStatusFilter({})),
          for (final st in LeadStatus.values)
            if (counts[st]! > 0 || active.contains(st))
              _chip(
                label: st.label,
                count: counts[st]!,
                color: st.fg,
                selected: active.length == 1 && active.contains(st),
                onTap: () => state.setLeadStatusFilter(active.length == 1 && active.contains(st) ? {} : {st}),
              ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Pressable(
        onTap: onTap,
        scale: 0.94,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.textPrimary : AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? AppColors.textPrimary : AppColors.surfaceHigh),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (color != null) ...[
                Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: AppText.labelMd.w(selected ? FontWeight.w700 : FontWeight.w500)
                      .c(selected ? Colors.white : AppColors.textPrimary)),
              const SizedBox(width: 6),
              Text('$count',
                  style: AppText.labelMd.w(FontWeight.w600)
                      .c(selected ? Colors.white.withValues(alpha: 0.7) : AppColors.textPlaceholder)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quick stage picker opened by long-pressing a lead card.
void showQuickStageSheet(BuildContext context, Lead lead) {
  final s = context.read<AppState>();
  showActionSheet(
    context,
    title: '${lead.name} · move to stage',
    actions: [
      for (final st in LeadStatus.values)
        SheetAction(
          icon: st == lead.status ? PhosphorIconsFill.checkCircle : PhosphorIconsDuotone.flag,
          label: st == lead.status ? '${st.label} (current)' : st.label,
          subtitle: st.description,
          onTap: () {
            if (st == lead.status) return;
            s.setLeadStatus(lead, st);
            Toast.show('${Fmt.firstName(lead.name)} moved to ${st.label}');
          },
        ),
    ],
  );
}

class _ActiveFilter extends StatelessWidget {
  const _ActiveFilter({required this.label, required this.onClear, this.icon});
  final String label;
  final IconData? icon;
  final VoidCallback onClear;
  static const color = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onClear,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 6)],
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(label, style: AppText.labelSm.c(color), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 6),
            const Icon(PhosphorIconsBold.x, size: 13, color: color),
          ],
        ),
      ),
    );
  }
}

/// Clean lead card: avatar · name + stage · phone · source/time · call & WhatsApp.
/// Tap → details. Long-press → change stage.
class LeadCard extends StatelessWidget {
  const LeadCard({super.key, required this.lead});
  final Lead lead;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final l = lead;
    final source = s.uploadById(l.uploadId)?.title ?? l.sourceTitle ?? 'Added manually';
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      onLongPress: () => showQuickStageSheet(context, l),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LeadDetailsScreen(leadId: l.id)),
      ),
      child: Row(
        children: [
          Hero(tag: 'lead-avatar-${l.id}', child: InitialsAvatar(l.name, size: 48)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(l.name,
                          style: AppText.bodyLg.w(l.seen ? FontWeight.w600 : FontWeight.w800).s(16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(l.status),
                  ],
                ),
                const SizedBox(height: 2),
                Text(Fmt.phone(l.phone), style: AppText.labelMd.c(AppColors.textSecondary)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(source,
                          style: AppText.caption.c(AppColors.textPlaceholder),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    Text(' · ${Fmt.timeAgo(l.createdAt)}', style: AppText.caption.c(AppColors.textPlaceholder)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _QuickAction(
            icon: PhosphorIconsFill.phone,
            bg: AppColors.primaryTint,
            fg: AppColors.primary,
            label: 'Call',
            onTap: () => Contact.call(s, l),
          ),
          const SizedBox(width: 8),
          _QuickAction(
            icon: PhosphorIconsFill.whatsappLogo,
            bg: const Color(0xFFDCFCE7),
            fg: AppColors.whatsappDeep,
            label: 'WhatsApp',
            onTap: () => Contact.whatsapp(s, l),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.bg, required this.fg, required this.onTap, required this.label});
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        scale: 0.88,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(icon, size: 19, color: fg),
        ),
      ),
    );
  }
}
