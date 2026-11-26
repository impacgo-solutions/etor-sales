import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/lead.dart';
import '../../data/models/platform.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import 'lead_details_screen.dart';

/// Create or edit a lead.
class LeadFormScreen extends StatefulWidget {
  const LeadFormScreen({super.key, this.existing});
  final Lead? existing;

  @override
  State<LeadFormScreen> createState() => _LeadFormScreenState();
}

class _LeadFormScreenState extends State<LeadFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(
      text: widget.existing == null
          ? ''
          : widget.existing!.phone.length > 10
              ? widget.existing!.phone.substring(widget.existing!.phone.length - 10)
              : widget.existing!.phone);
  late final _budget = TextEditingController(text: widget.existing?.budget);
  late final _pref = TextEditingController(text: widget.existing?.preference);
  late final _loc = TextEditingController(text: widget.existing?.location);
  late AdPlatform _platform = widget.existing?.platform ?? AdPlatform.instagram;
  late LeadStatus _status = widget.existing?.status ?? LeadStatus.newLead;
  late String? _uploadId = widget.existing?.uploadId;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    for (final c in [_name, _phone, _budget, _pref, _loc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    final s = context.read<AppState>();
    if (_editing) {
      s.updateLead(
        widget.existing!,
        name: _name.text,
        phone: _phone.text,
        platform: _platform,
        uploadId: _uploadId,
        clearUpload: _uploadId == null,
        status: _status,
        budget: _budget.text,
        preference: _pref.text,
        location: _loc.text,
      );
      Navigator.pop(context);
      Toast.show('Lead updated');
    } else {
      final l = s.addLead(
        name: _name.text,
        phone: _phone.text,
        platform: _platform,
        uploadId: _uploadId,
        status: _status,
        budget: _budget.text,
        preference: _pref.text,
        location: _loc.text,
      );
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => LeadDetailsScreen(leadId: l.id)));
      Toast.show('Lead added to pipeline');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ad = s.uploadById(_uploadId);
    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(icon: PhosphorIconsBold.x, onTap: () => Navigator.pop(context)),
        title: Text(_editing ? 'Edit Lead' : 'New Lead'),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              const FieldLabel('Full name'),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                style: AppText.bodyMd,
                decoration: const InputDecoration(
                  hintText: 'e.g. Ananya Sharma',
                  prefixIcon: Icon(PhosphorIconsRegular.user, size: 20),
                ),
                validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the lead\'s name' : null,
              ),
              const SizedBox(height: 18),
              const FieldLabel('Mobile number'),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                style: AppText.bodyMd,
                decoration: InputDecoration(
                  hintText: '98450 12849',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 8),
                    child: Text('+91', style: AppText.bodyLg.w(FontWeight.w600)),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                ),
                validator: (v) {
                  final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  if (d.length != 10) return 'Enter a valid 10-digit mobile number';
                  if (!RegExp(r'^[6-9]').hasMatch(d)) return 'Indian mobile numbers start with 6–9';
                  return null;
                },
              ),
              const SizedBox(height: 18),
              const FieldLabel('Budget'),
              TextFormField(
                controller: _budget,
                textInputAction: TextInputAction.next,
                style: AppText.bodyMd,
                decoration: const InputDecoration(
                  hintText: '₹45 Lakhs – ₹60 Lakhs',
                  prefixIcon: Icon(PhosphorIconsRegular.currencyInr, size: 20),
                ),
              ),
              const SizedBox(height: 18),
              const FieldLabel('Preference'),
              TextFormField(
                controller: _pref,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                style: AppText.bodyMd,
                decoration: const InputDecoration(hintText: 'Half-acre farmland with fruit trees & road frontage'),
              ),
              const SizedBox(height: 18),
              const FieldLabel('Location'),
              TextFormField(
                controller: _loc,
                textCapitalization: TextCapitalization.words,
                style: AppText.bodyMd,
                decoration: const InputDecoration(
                  hintText: 'Bengaluru (Koramangala)',
                  prefixIcon: Icon(PhosphorIconsRegular.mapPin, size: 20),
                ),
              ),
              const SizedBox(height: 22),
              const FieldLabel('Source platform'),
              Row(
                children: [
                  for (final p in AdPlatform.values) ...[
                    Expanded(
                      child: Pressable(
                        onTap: () => setState(() => _platform = p),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 48,
                          decoration: BoxDecoration(
                            color: _platform == p ? AppColors.primarySoft : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _platform == p ? AppColors.primary : AppColors.surfaceHigh,
                              width: _platform == p ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              PlatformGlyph(p, size: 20),
                              const SizedBox(width: 6),
                              Flexible(child: Text(p.label, style: AppText.labelMd, overflow: TextOverflow.ellipsis)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (p != AdPlatform.values.last) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 22),
              const FieldLabel('Source ad'),
              Pressable(
                scale: 0.98,
                onTap: () => _pickAd(context, s),
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.megaphone, size: 20, color: AppColors.textSecondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(ad?.title ?? 'Added manually (no ad)',
                            style: AppText.bodyMd.c(ad == null ? AppColors.textPlaceholder : AppColors.textPrimary),
                            overflow: TextOverflow.ellipsis),
                      ),
                      const Icon(PhosphorIconsBold.caretUpDown, size: 16, color: AppColors.textPlaceholder),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const FieldLabel('Pipeline stage'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final st in LeadStatus.values)
                    PillChip(
                      label: st.label,
                      dot: st.fg,
                      tonal: true,
                      height: 38,
                      selected: _status == st,
                      onTap: () => setState(() => _status = st),
                    ),
                ],
              ),
              const SizedBox(height: 32),
              AppButton(
                label: _editing ? 'Save changes' : 'Add lead',
                icon: _editing ? PhosphorIconsBold.check : PhosphorIconsBold.userPlus,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _pickAd(BuildContext context, AppState s) {
    showActionSheet(
      context,
      title: 'Which ad brought this lead?',
      actions: [
        SheetAction(
          icon: PhosphorIconsDuotone.userCircle,
          label: 'Added manually (no ad)',
          onTap: () => setState(() => _uploadId = null),
        ),
        for (final u in s.sortedUploads.take(8))
          SheetAction(
            icon: PhosphorIconsDuotone.megaphone,
            label: u.title,
            subtitle: u.status.name[0].toUpperCase() + u.status.name.substring(1),
            onTap: () => setState(() => _uploadId = u.id),
          ),
      ],
    );
  }
}
