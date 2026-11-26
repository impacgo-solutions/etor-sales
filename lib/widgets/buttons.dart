import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import 'pressable.dart';

enum ButtonVariant { primary, secondary, outline, ghost, whatsapp, danger, neutral }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = ButtonVariant.primary,
    this.loading = false,
    this.height = 52,
    this.expand = true,
    this.loadingLabel,
    this.emoji,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final ButtonVariant variant;
  final bool loading;
  final double height;
  final bool expand;
  final String? loadingLabel;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null && !loading;
    final (bg, fg, border, shadow) = switch (variant) {
      ButtonVariant.primary => (AppColors.primary, Colors.white, null, AppColors.shadowPrimary),
      ButtonVariant.secondary => (AppColors.primaryTint, AppColors.primary, null, null),
      ButtonVariant.outline => (AppColors.surface, AppColors.textPrimary, AppColors.divider, AppColors.shadowL1),
      ButtonVariant.ghost => (Colors.transparent, AppColors.textSecondary, null, null),
      ButtonVariant.whatsapp => (
          AppColors.whatsapp,
          Colors.white,
          null,
          const [BoxShadow(color: Color(0x4025D366), blurRadius: 16, offset: Offset(0, 4))]
        ),
      ButtonVariant.danger => (AppColors.errorTint, AppColors.error, null, null),
      ButtonVariant.neutral => (AppColors.surfaceHigh, AppColors.textPrimary, null, null),
    };

    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(a), child: c),
      ),
      child: loading
          ? Row(
              key: const ValueKey('loading'),
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
                ),
                if (loadingLabel != null) ...[
                  const SizedBox(width: 10),
                  Text(loadingLabel!, style: AppText.bodyLg.w(FontWeight.w600).c(fg)),
                ],
              ],
            )
          : Row(
              key: ValueKey(label),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: 8)],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyLg.w(FontWeight.w600).c(fg).s(height < 44 ? 13 : 16),
                  ),
                ),
                if (emoji != null) ...[const SizedBox(width: 8), Text(emoji!, style: const TextStyle(fontSize: 18))],
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(trailingIcon, size: 18, color: fg),
                ],
              ],
            ),
    );

    return Pressable(
      onTap: loading ? null : onPressed,
      scale: 0.97,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: disabled ? 0.45 : 1,
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: height < 44 ? 14 : 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(height < 44 ? 999 : AppRadius.button),
            border: border == null ? null : Border.all(color: border),
            boxShadow: disabled ? null : shadow,
          ),
          child: content,
        ),
      ),
    );
  }
}

/// Round icon button used in headers (bell, close, back...).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 40,
    this.iconSize = 22,
    this.bg = Colors.transparent,
    this.fg = AppColors.textPrimary,
    this.badge = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color bg;
  final Color fg;
  final bool badge;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = Pressable(
      onTap: onTap,
      scale: 0.9,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: iconSize, color: fg),
            if (badge)
              Positioned(
                top: size * 0.2,
                right: size * 0.22,
                child: Container(
                  width: 9,
                  height: 9,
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
    );
    return tooltip == null ? btn : Semantics(label: tooltip, button: true, child: btn);
  }
}
