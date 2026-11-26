import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/utils/format.dart';
import '../data/models/lead.dart';
import '../data/models/platform.dart';
import '../data/models/upload.dart';
import 'pressable.dart';

/// Level-1 card: white, 20px radius, hairline border, ambient shadow.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.onLongPress,
    this.color = AppColors.surface,
    this.radius = AppRadius.card,
    this.border = true,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color color;
  final double radius;
  final bool border;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border ? Border.all(color: AppColors.surfaceHigh.withValues(alpha: 0.7)) : null,
        boxShadow: AppColors.shadowL1,
      ),
      child: child,
    );
    return onTap == null && onLongPress == null
        ? box
        : Pressable(onTap: onTap, onLongPress: onLongPress, scale: 0.985, child: box);
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key, this.large = false});
  final LeadStatus status;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 10, vertical: large ? 6 : 3),
      decoration: BoxDecoration(color: status.bg, borderRadius: BorderRadius.circular(999)),
      child: Text(status.label, style: AppText.labelSm.c(status.fg).s(large ? 12 : 11.5)),
    );
  }
}

/// Live / Draft / Paused / Ended badge used over ad thumbnails.
class UploadStatusBadge extends StatelessWidget {
  const UploadStatusBadge(this.status, {super.key});
  final UploadStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, dot) = switch (status) {
      UploadStatus.live => (AppColors.primaryFixed.withValues(alpha: 0.95), AppColors.onPrimaryFixedVariant, AppColors.primary),
      UploadStatus.draft => (AppColors.surfaceHighest.withValues(alpha: 0.92), const Color(0xFF3E4A3F), AppColors.textSecondary),
      UploadStatus.paused => (AppColors.warmTint.withValues(alpha: 0.95), AppColors.warmText, AppColors.warm),
      UploadStatus.ended => (Colors.black.withValues(alpha: 0.55), Colors.white, Colors.white70),
    };
    Widget dotW = Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle));
    if (status == UploadStatus.live) {
      dotW = dotW
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .fade(begin: 1, end: 0.35, duration: 900.ms, curve: Curves.easeInOut);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 8)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [dotW, const SizedBox(width: 6), Text(status.label, style: AppText.labelSm.c(fg))],
      ),
    );
  }
}

/// Brand-accurate circular platform glyph.
class PlatformGlyph extends StatelessWidget {
  const PlatformGlyph(this.platform, {super.key, this.size = 20, this.ring});
  final AdPlatform platform;
  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: platform.gradient,
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring!, width: 2),
      ),
      child: Icon(platform.icon, size: size * 0.6, color: Colors.white),
    );
  }
}

/// Overlapping stack of platform glyphs.
class PlatformStack extends StatelessWidget {
  const PlatformStack(this.platforms, {super.key, this.size = 22, this.ring = AppColors.surfaceLow});
  final Iterable<AdPlatform> platforms;
  final double size;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    final list = AdPlatform.values.where(platforms.contains).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: size,
      width: size + (list.length - 1) * size * 0.6,
      child: Stack(
        children: [
          for (var i = 0; i < list.length; i++)
            Positioned(left: i * size * 0.6, child: PlatformGlyph(list[i], size: size, ring: ring)),
        ],
      ),
    );
  }
}

/// Initials avatar with a stable pastel palette, or a brand gradient.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {super.key, this.size = 52, this.gradient = false});
  final String name;
  final double size;
  final bool gradient;

  static const _palette = [
    (Color(0xFFFEF3C7), Color(0xFF92400E)),
    (Color(0xFFFFE4E6), Color(0xFF9F1239)),
    (Color(0xFFE0F2FE), Color(0xFF075985)),
    (Color(0xFFD1FAE5), Color(0xFF065F46)),
    (Color(0xFFEDE9FE), Color(0xFF5B21B6)),
    (Color(0xFFFFEDD5), Color(0xFF9A3412)),
    (Color(0xFFE0E7FF), Color(0xFF3730A3)),
    (Color(0xFFCCFBF1), Color(0xFF115E59)),
  ];

  @override
  Widget build(BuildContext context) {
    final hash = name.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x7fffffff);
    final (bg, fg) = _palette[hash % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gradient ? null : bg,
        gradient: gradient ? AppColors.primaryGradient : null,
        boxShadow: gradient
            ? const [BoxShadow(color: Color(0x40006B32), blurRadius: 16, offset: Offset(0, 6))]
            : null,
      ),
      child: Text(
        Fmt.initials(name),
        style: AppText.headlineSm.s(size * 0.34).w(FontWeight.w700).c(gradient ? Colors.white : fg),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.count, this.action, this.onAction, this.trailing});
  final String title;
  final int? count;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: AppText.headlineSm.w(FontWeight.w700)),
        if (count != null) ...[
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(minWidth: 22),
            height: 22,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(999)),
            child: Text('$count', style: AppText.caption.w(FontWeight.w600)),
          ),
        ],
        const Spacer(),
        ?trailing,
        if (action != null)
          Pressable(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Text(action!, style: AppText.labelMd.w(FontWeight.w600).c(AppColors.primary)),
            ),
          ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 32, color: AppColors.primary),
          ),
          const SizedBox(height: 18),
          Text(title, style: AppText.headlineSm, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(message,
              style: AppText.bodyMd.c(AppColors.textSecondary).s(14), textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.96, 0.96));
  }
}

/// Uppercase field label + optional counter, e.g. "TITLE        32 / 80".
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.trailing});
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2, bottom: 8),
      child: Row(
        children: [
          Text(text.toUpperCase(), style: AppText.overline.c(AppColors.textPrimary)),
          const Spacer(),
          if (trailing != null) Text(trailing!, style: AppText.caption.c(AppColors.textMuted)),
        ],
      ),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          margin: const EdgeInsets.only(top: 10, bottom: 6),
          width: 40,
          height: 5,
          decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(999)),
        ),
      );
}

/// Choice chip in pill form (filters, tags, durations).
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.icon,
    this.dot,
    this.height = 40,
    this.selectedColor = AppColors.primary,
    this.tonal = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? dot;
  final double height;
  final Color selectedColor;

  /// Tonal = light tint when selected (tags), otherwise solid (filters).
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? (tonal ? AppColors.primaryTint : selectedColor) : AppColors.surface;
    final fg = selected ? (tonal ? AppColors.primary : Colors.white) : AppColors.textPrimary;
    final borderColor = selected
        ? (tonal ? AppColors.primaryBright.withValues(alpha: 0.35) : selectedColor)
        : AppColors.surfaceHigh;
    return Pressable(
      onTap: onTap,
      scale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor),
          boxShadow: selected && !tonal
              ? [BoxShadow(color: selectedColor.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))]
              : AppColors.shadowL1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot != null) ...[
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
              const SizedBox(width: 8),
            ],
            if (icon != null) ...[
              Icon(icon, size: 16, color: selected ? fg : AppColors.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(label, style: AppText.labelMd.w(selected ? FontWeight.w700 : FontWeight.w500).c(fg)),
          ],
        ),
      ),
    );
  }
}

/// Brand mark: green rounded square with a building glyph.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 34});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(size * 0.32),
          boxShadow: const [BoxShadow(color: Color(0x33006B32), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: Icon(PhosphorIconsFill.buildings, color: Colors.white, size: size * 0.56),
      );
}
