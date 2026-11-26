import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Frosted dark toast that floats above content — used for confirmations
/// ("Copied to clipboard"), undo actions and incoming-lead alerts.
abstract final class Toast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(
    String message, {
    IconData icon = PhosphorIconsFill.checkCircle,
    Color iconColor = AppColors.primaryFixed,
    String? actionLabel,
    VoidCallback? onAction,
    VoidCallback? onTap,
    Duration duration = const Duration(milliseconds: 2600),
    bool top = false,
  }) {
    final overlay = rootNavigatorKey.currentState?.overlay;
    if (overlay == null) return;
    hide();
    final key = GlobalKey<_ToastViewState>();
    _entry = OverlayEntry(
      builder: (_) => _ToastView(
        key: key,
        message: message,
        icon: icon,
        iconColor: iconColor,
        actionLabel: actionLabel,
        top: top,
        onTap: onTap == null
            ? null
            : () {
                hide();
                onTap();
              },
        onAction: onAction == null
            ? null
            : () {
                hide();
                onAction();
              },
      ),
    );
    overlay.insert(_entry!);
    _timer = Timer(duration, () => key.currentState?.dismiss());
  }

  static void hide() {
    _timer?.cancel();
    _entry?.remove();
    _entry = null;
  }
}

class _ToastView extends StatefulWidget {
  const _ToastView({
    super.key,
    required this.message,
    required this.icon,
    required this.iconColor,
    required this.top,
    this.actionLabel,
    this.onAction,
    this.onTap,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final bool top;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onTap;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))..forward();

  Future<void> dismiss() async {
    if (!mounted) return;
    await _c.reverse();
    Toast.hide();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final anim = CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
    return Positioned(
      left: 16,
      right: 16,
      top: widget.top ? mq.padding.top + 8 : null,
      bottom: widget.top ? null : mq.padding.bottom + 100,
      child: FadeTransition(
        opacity: _c,
        child: SlideTransition(
          position: Tween(begin: Offset(0, widget.top ? -0.6 : 0.6), end: Offset.zero).animate(anim),
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: widget.onTap,
              onVerticalDragEnd: (_) => dismiss(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.inverseSurface.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppColors.shadowL2,
                ),
                child: Row(
                  children: [
                    Icon(widget.icon, color: widget.iconColor, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(widget.message,
                          style: AppText.labelMd.c(Colors.white).w(FontWeight.w500), maxLines: 2),
                    ),
                    if (widget.actionLabel != null)
                      GestureDetector(
                        onTap: widget.onAction,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(widget.actionLabel!,
                              style: AppText.labelMd.w(FontWeight.w700).c(AppColors.primaryFixedDim)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
