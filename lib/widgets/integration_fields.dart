import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../data/models/integration.dart';
import 'buttons.dart';
import 'pressable.dart';
import 'toast.dart';

/// Label + optional helper line used above integration inputs.
class IntegrationLabel extends StatelessWidget {
  const IntegrationLabel(this.label, {super.key, this.helper, this.required = false, this.secret = false});
  final String label;
  final String? helper;
  final bool required;
  final bool secret;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: Text(label, style: AppText.labelMd.w(FontWeight.w700))),
              if (required) Text(' *', style: AppText.labelMd.w(FontWeight.w700).c(AppColors.error)),
              if (secret) ...[
                const SizedBox(width: 6),
                const Icon(PhosphorIconsFill.lockSimple, size: 12, color: AppColors.textMuted),
              ],
            ],
          ),
          if (helper != null) ...[
            const SizedBox(height: 2),
            Text(helper!, style: AppText.caption.s(12)),
          ],
        ],
      ),
    );
  }
}

/// Write-only secret input. Hidden by default; shows the masked hint of the
/// value already stored on the server ("leave blank to keep").
class SecretField extends StatefulWidget {
  const SecretField({
    super.key,
    required this.controller,
    required this.label,
    this.helper,
    this.hint,
    this.currentHint,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final String? hint;

  /// Masked value already configured on the server, if any.
  final String? currentHint;
  final String? Function(String)? validator;

  @override
  State<SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<SecretField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final hasCurrent = widget.currentHint != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntegrationLabel(widget.label, helper: widget.helper, required: !hasCurrent, secret: true),
        if (hasCurrent)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                const Icon(PhosphorIconsFill.checkCircle, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text('Saved on server: ', style: AppText.caption.s(12).c(AppColors.onPrimaryFixedVariant)),
                Text(widget.currentHint!,
                    style: AppText.caption.s(12).w(FontWeight.w700).c(AppColors.onPrimaryFixedVariant)
                        .copyWith(fontFamily: 'monospace')),
                const Spacer(),
                Flexible(
                  child: Text('Leave blank to keep',
                      style: AppText.caption.s(11).c(AppColors.textSecondary), overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        TextFormField(
          controller: widget.controller,
          obscureText: _obscure,
          enableSuggestions: false,
          autocorrect: false,
          keyboardType: TextInputType.visiblePassword,
          style: AppText.bodyMd.copyWith(fontFamily: _obscure ? null : 'monospace'),
          validator: widget.validator == null ? null : (v) => widget.validator!(v ?? ''),
          decoration: InputDecoration(
            hintText: hasCurrent ? 'Paste new value to replace' : widget.hint,
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Paste',
                  icon: const Icon(PhosphorIconsRegular.clipboardText, size: 20),
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (data?.text != null) widget.controller.text = data!.text!.trim();
                  },
                ),
                IconButton(
                  tooltip: _obscure ? 'Show' : 'Hide',
                  icon: Icon(_obscure ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash, size: 20),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Read-only value with a copy button (webhook URL, verify token...).
class CopyField extends StatelessWidget {
  const CopyField({super.key, required this.label, required this.value, this.helper, this.onRegenerate});
  final String label;
  final String value;
  final String? helper;
  final VoidCallback? onRegenerate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntegrationLabel(label, helper: helper),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(color: AppColors.surfaceHigh),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(value,
                    maxLines: 2, style: AppText.labelMd.copyWith(fontFamily: 'monospace', height: 1.4)),
              ),
              if (onRegenerate != null)
                IconButton(
                  tooltip: 'Regenerate',
                  icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 19, color: AppColors.textSecondary),
                  onPressed: onRegenerate,
                ),
              IconButton(
                tooltip: 'Copy',
                icon: const Icon(PhosphorIconsRegular.copy, size: 19, color: AppColors.primary),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: value));
                  HapticFeedback.selectionClick();
                  Toast.show('$label copied');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Selectable list of remote assets (ad accounts, pages, channels).
class AssetPicker extends StatelessWidget {
  const AssetPicker({
    super.key,
    required this.label,
    required this.assets,
    required this.selected,
    required this.onSelect,
    required this.icon,
    this.optional = false,
  });

  final String label;
  final List<RemoteAsset> assets;
  final RemoteAsset? selected;
  final ValueChanged<RemoteAsset?> onSelect;
  final IconData icon;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntegrationLabel(label, required: !optional),
        if (assets.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.warmTint, borderRadius: BorderRadius.circular(14)),
            child: Text('None found for these credentials. Check the system user has access in Business Settings.',
                style: AppText.caption.s(12).c(AppColors.warmText)),
          ),
        for (final a in assets)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Pressable(
              scale: 0.98,
              onTap: () => onSelect(selected?.id == a.id && optional ? null : a),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected?.id == a.id ? AppColors.primarySoft : AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected?.id == a.id ? AppColors.primary : AppColors.surfaceHigh,
                    width: selected?.id == a.id ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.name, style: AppText.bodyLg, maxLines: 1, overflow: TextOverflow.ellipsis),
                          if (a.subtitle != null) Text(a.subtitle!, style: AppText.caption.s(12)),
                        ],
                      ),
                    ),
                    Icon(
                      selected?.id == a.id ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
                      size: 22,
                      color: selected?.id == a.id ? AppColors.primary : AppColors.surfaceHighest,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 1 — 2 — 3 progress header for setup wizards.
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.steps, required this.current});
  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i <= current ? AppColors.primary : AppColors.surfaceHigh,
                    shape: BoxShape.circle,
                  ),
                  child: i < current
                      ? const Icon(PhosphorIconsBold.check, size: 14, color: Colors.white)
                      : Text('${i + 1}',
                          style: AppText.labelSm.c(i == current ? Colors.white : AppColors.textSecondary)),
                ),
                const SizedBox(height: 6),
                Text(steps[i],
                    style: AppText.caption.s(11.5).w(i == current ? FontWeight.w700 : FontWeight.w500)
                        .c(i <= current ? AppColors.textPrimary : AppColors.textMuted),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Expandable "Where do I find these?" help box with numbered steps.
class HelpSteps extends StatelessWidget {
  const HelpSteps({super.key, required this.title, required this.steps, this.linkLabel, this.onLink});
  final String title;
  final List<String> steps;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.coldTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          shape: const RoundedRectangleBorder(),
          leading: const Icon(PhosphorIconsDuotone.question, color: AppColors.coldText, size: 22),
          title: Text(title, style: AppText.labelMd.w(FontWeight.w700).c(AppColors.coldText)),
          children: [
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: AppColors.coldText, shape: BoxShape.circle),
                      child: Text('${i + 1}', style: AppText.caption.s(10.5).w(FontWeight.w700).c(Colors.white)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(steps[i], style: AppText.labelMd.c(AppColors.textPrimary))),
                  ],
                ),
              ),
            if (linkLabel != null)
              Align(
                alignment: Alignment.centerLeft,
                child: AppButton(
                  label: linkLabel!,
                  trailingIcon: PhosphorIconsBold.arrowSquareOut,
                  height: 36,
                  expand: false,
                  variant: ButtonVariant.outline,
                  onPressed: onLink,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
