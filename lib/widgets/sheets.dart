import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import 'buttons.dart';
import 'common.dart';
import 'pressable.dart';

/// Rounded modal sheet with a grab handle.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool scrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: scrollControlled,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
    ),
    builder: builder,
  );
}

class SheetAction {
  const SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;
}

/// iOS-style action list sheet.
Future<void> showActionSheet(BuildContext context, {String? title, required List<SheetAction> actions}) {
  return showAppSheet(
    context,
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetHandle(),
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
                child: Text(title, style: AppText.headlineSm, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            for (final a in actions)
              Pressable(
                onTap: () {
                  Navigator.pop(ctx);
                  a.onTap();
                },
                scale: 0.98,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: a.destructive ? AppColors.errorTint : AppColors.primaryTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(a.icon, size: 20, color: a.destructive ? AppColors.error : AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.label,
                                style: AppText.bodyLg.c(a.destructive ? AppColors.error : AppColors.textPrimary)),
                            if (a.subtitle != null) Text(a.subtitle!, style: AppText.caption),
                          ],
                        ),
                      ),
                      const Icon(PhosphorIconsRegular.caretRight, size: 16, color: AppColors.textPlaceholder),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'Confirm',
  bool destructive = false,
  IconData icon = PhosphorIconsDuotone.warningCircle,
}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: destructive ? AppColors.errorTint : AppColors.primaryTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: destructive ? AppColors.error : AppColors.primary),
            ),
            const SizedBox(height: 14),
            Text(title, style: AppText.headlineSm, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message, style: AppText.bodyMd.c(AppColors.textSecondary).s(14), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    height: 48,
                    variant: ButtonVariant.neutral,
                    onPressed: () => Navigator.pop(ctx, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: confirm,
                    height: 48,
                    variant: destructive ? ButtonVariant.danger : ButtonVariant.primary,
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return r ?? false;
}

/// Single-field text prompt (notes, account handle, ...).
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String? hint,
  String initial = '',
  String confirm = 'Save',
  int maxLines = 1,
  int? maxLength,
}) {
  final ctrl = TextEditingController(text: initial);
  return showAppSheet<String>(
    context,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHandle(),
          const SizedBox(height: 8),
          Text(title, style: AppText.headlineSm),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            autofocus: true,
            maxLines: maxLines,
            minLines: 1,
            maxLength: maxLength,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.bodyMd,
            decoration: InputDecoration(hintText: hint),
          ),
          const SizedBox(height: 12),
          AppButton(label: confirm, onPressed: () => Navigator.pop(ctx, ctrl.text.trim())),
        ],
      ),
    ),
  );
}
