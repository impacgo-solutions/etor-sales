import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../state/app_state.dart';
import 'buttons.dart';
import 'common.dart';
import 'pressable.dart';

/// Frosted top header: brand mark, notifications bell, profile avatar.
class BrandTopBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final top = MediaQuery.of(context).padding.top;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.only(top: top, left: 16, right: 10),
          height: top + 60,
          decoration: BoxDecoration(
            color: AppColors.canvas.withValues(alpha: 0.85),
            boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 1))],
          ),
          child: Row(
            children: [
              const BrandMark(size: 34),
              const SizedBox(width: 10),
              Text('Etor Sales', style: AppText.headlineSm.w(FontWeight.w800).s(18)),
              const Spacer(),
              CircleIconButton(
                icon: PhosphorIconsRegular.bell,
                tooltip: 'Notifications',
                badge: state.unreadNotifications > 0,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                ),
              ),
              const SizedBox(width: 6),
              Pressable(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
                child: Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
                      child: InitialsAvatar(state.profile.name, size: 34, gradient: true),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBright,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.canvas, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
