import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../data/models/lead.dart';
import '../data/models/platform.dart';
import '../state/app_state.dart';
import '../widgets/pressable.dart';
import '../widgets/toast.dart';
import 'home/home_screen.dart';
import 'leads/lead_details_screen.dart';
import 'leads/leads_screen.dart';
import 'upload/upload_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  StreamSubscription<Lead>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = context.read<AppState>().onNewLead.listen((lead) {
      HapticFeedback.mediumImpact();
      Toast.show(
        'New lead · ${lead.name} via ${lead.platform.label}',
        icon: PhosphorIconsFill.userCirclePlus,
        actionLabel: 'View',
        top: true,
        duration: const Duration(seconds: 4),
        onAction: () => _openLead(lead),
        onTap: () => _openLead(lead),
      );
    });
  }

  void _openLead(Lead lead) {
    rootNavigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => LeadDetailsScreen(leadId: lead.id)),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.surface,
      ),
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: state.tab,
          children: const [HomeScreen(), LeadsScreen()],
        ),
        bottomNavigationBar: _BottomBar(
          index: state.tab,
          leadsBadge: state.unseenLeads > 0,
          onTab: state.setTab,
          onAdd: () => Navigator.of(context).push(
            MaterialPageRoute(fullscreenDialog: true, builder: (_) => const UploadScreen()),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onTab, required this.onAdd, required this.leadsBadge});
  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback onAdd;
  final bool leadsBadge;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 72 + bottom,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            top: 6,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  padding: EdgeInsets.only(bottom: bottom),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.92),
                    boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 24, offset: Offset(0, -4))],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _NavItem(
                          label: 'Home',
                          icon: PhosphorIconsRegular.house,
                          activeIcon: PhosphorIconsFill.house,
                          active: index == 0,
                          onTap: () => onTab(0),
                        ),
                      ),
                      const SizedBox(width: 88),
                      Expanded(
                        child: _NavItem(
                          label: 'Leads',
                          icon: PhosphorIconsRegular.usersThree,
                          activeIcon: PhosphorIconsFill.usersThree,
                          active: index == 1,
                          badge: leadsBadge,
                          onTap: () => onTab(1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: -18,
            child: Pressable(
              onTap: onAdd,
              scale: 0.92,
              child: Semantics(
                label: 'Upload ad or campaign',
                button: true,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.canvas, width: 4),
                    boxShadow: const [
                      BoxShadow(color: Color(0x59006B32), blurRadius: 20, offset: Offset(0, 8)),
                    ],
                  ),
                  child: const Icon(PhosphorIconsBold.plus, color: Colors.white, size: 26),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.active,
    required this.onTap,
    this.badge = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool active;
  final bool badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.textSecondary;
    return Pressable(
      onTap: onTap,
      scale: 0.9,
      child: SizedBox(
        height: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: Icon(active ? activeIcon : icon, key: ValueKey(active), size: 25, color: color),
                ),
                if (badge)
                  Positioned(
                    top: -2,
                    right: -4,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBright,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(label, style: AppText.caption.w(active ? FontWeight.w700 : FontWeight.w500).c(color).s(11.5)),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: active ? 16 : 0,
              height: 3,
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(9)),
            ),
          ],
        ),
      ),
    );
  }
}
