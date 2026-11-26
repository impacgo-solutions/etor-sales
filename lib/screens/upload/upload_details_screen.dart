import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/utils/media_picker.dart';
import '../../data/models/media.dart';
import '../../data/models/upload.dart';
import '../../data/seed.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/media_view.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import '../boost/boost_sheet.dart';
import '../media/media_preview_screen.dart';

/// Step 2: title, caption & tags. Also used to edit an existing upload.
class UploadDetailsScreen extends StatefulWidget {
  const UploadDetailsScreen({super.key, this.media, this.existing})
      : assert(media != null || existing != null);

  final MediaRef? media;
  final Upload? existing;

  @override
  State<UploadDetailsScreen> createState() => _UploadDetailsScreenState();
}

class _UploadDetailsScreenState extends State<UploadDetailsScreen> {
  static const _titleMax = 80;
  static const _captionMax = 300;

  final _form = GlobalKey<FormState>();
  late MediaRef _media = widget.existing?.media ?? widget.media!;
  late final _title = TextEditingController(text: widget.existing?.title ?? _suggestTitle());
  late final _caption = TextEditingController(text: widget.existing?.caption ?? '');
  late final Set<String> _tags = {...?widget.existing?.tags};
  bool _saving = false;

  bool get _editing => widget.existing != null;

  String _suggestTitle() {
    final name = widget.media?.fileName;
    if (name == null) return '';
    final base = name.split('.').first.replaceAll(RegExp(r'[_\-]+'), ' ').trim();
    if (base.isEmpty || RegExp(r'^(img|vid|pxl|mvimg|image|video)?\s*\d').hasMatch(base.toLowerCase())) return '';
    return base.split(' ').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
  }

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
    _caption.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _clear() async {
    if (_title.text.isEmpty && _caption.text.isEmpty && _tags.isEmpty) return;
    final ok = await confirmDialog(context,
        title: 'Clear all fields?', message: 'Title, caption and tags will be reset.', confirm: 'Clear', destructive: true);
    if (!ok) return;
    _title.clear();
    _caption.clear();
    setState(_tags.clear);
  }

  int _captionStyle = 0;

  /// Builds a conversion-focused caption from the title & selected tags.
  /// Each tap cycles to a different tone.
  void _suggestCaption() {
    final title = _title.text.trim().isEmpty ? 'our new farmland project' : _title.text.trim();
    final tags = _tags.toList();
    final perks = <String>[
      if (tags.contains('Clear Titles')) 'clear titles',
      if (tags.contains('Gated Community')) 'gated security',
      if (tags.contains('Drip Irrigation')) 'drip irrigation',
      if (tags.contains('Road Facing')) 'road frontage',
      if (tags.contains('Ready to Register')) 'ready-to-register plots',
    ];
    final perkText = perks.isEmpty ? 'clear titles, gated access & lush greenery' : perks.join(', ');
    final place = tags.contains('Bangalore North') ? ' in Bangalore North' : ' near the city';
    final hot = tags.contains('Hot Listing') ? '🔥 Limited plots left! ' : '';
    final templates = [
      '$hot$title$place. Premium managed farmland with $perkText. Book a free site visit today — tap to inquire!',
      'Own a piece of nature 🌿 $title offers $perkText$place. Weekend getaway today, smart investment tomorrow. DM to know pricing!',
      '${hot}Looking for farmland that grows in value? $title$place — $perkText. Site visits open this weekend. Tap "Learn more" 👇',
    ];
    final text = templates[_captionStyle % templates.length];
    _captionStyle++;
    _caption.text = text.length > _captionMax ? text.substring(0, _captionMax) : text;
    HapticFeedback.selectionClick();
  }

  Future<void> _replaceMedia() async {
    final m = await MediaPicker.fromGallery();
    if (m != null && mounted) {
      context.read<AppState>().addRecentMedia(m);
      setState(() => _media = m);
    }
  }

  Upload? _persist() {
    if (!_form.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return null;
    }
    final s = context.read<AppState>();
    final target = widget.existing ?? _created;
    if (target != null && s.uploadById(target.id) != null) {
      s.updateUpload(target, title: _title.text, caption: _caption.text, media: _media, tags: _tags.toList());
      return target;
    }
    return _created = s.createUpload(title: _title.text, caption: _caption.text, media: _media, tags: _tags.toList());
  }

  /// Draft created by an earlier "Save & Boost" tap (boost sheet dismissed).
  Upload? _created;

  Future<void> _saveAndBoost() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    final u = _persist();
    setState(() => _saving = false);
    if (u == null) return;
    await BoostSheet.show(context, u);
  }

  void _saveDraft() {
    FocusScope.of(context).unfocus();
    final u = _persist();
    if (u == null) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    Toast.show(_editing ? 'Changes saved' : 'Saved as draft', icon: PhosphorIconsFill.floppyDisk);
  }

  @override
  Widget build(BuildContext context) {
    final canBoost = !_editing || widget.existing!.status != UploadStatus.live;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: Pressable(
          onTap: () => Navigator.pop(context),
          child: Row(
            children: [
              const SizedBox(width: 14),
              const Icon(PhosphorIconsBold.caretLeft, size: 20),
              const SizedBox(width: 4),
              Text('Back', style: AppText.labelMd.w(FontWeight.w600)),
            ],
          ),
        ),
        title: Text(_editing ? 'Edit Upload' : 'New Upload'),
        actions: [
          Pressable(
            onTap: _clear,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Clear', style: AppText.labelMd.w(FontWeight.w600).c(AppColors.error)),
            ),
          ),
        ],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider()),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _form,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).padding.bottom + 24),
            children: [
              _Preview(
                media: _media,
                onPlay: () => Navigator.of(context).push(MaterialPageRoute(
                  fullscreenDialog: true,
                  builder: (_) => MediaPreviewScreen(media: _media, title: _title.text.isEmpty ? null : _title.text),
                )),
                onReplace: _replaceMedia,
              ),
              const SizedBox(height: 22),
              FieldLabel('Title', trailing: '${_title.text.length} / $_titleMax'),
              TextFormField(
                controller: _title,
                maxLength: _titleMax,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                style: AppText.bodyMd,
                decoration: const InputDecoration(
                  hintText: 'e.g. Green Acres Farmland Walkthrough',
                  counterText: '',
                  fillColor: Color(0xFFF7F9FB),
                ),
                validator: (v) => (v == null || v.trim().length < 3) ? 'Add a title (at least 3 characters)' : null,
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.only(left: 2, right: 2, bottom: 8),
                child: Row(
                  children: [
                    Text('CAPTION & PITCH', style: AppText.overline.c(AppColors.textPrimary)),
                    const SizedBox(width: 10),
                    Pressable(
                      onTap: _suggestCaption,
                      scale: 0.92,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFE6F7EC), Color(0xFFEDE9FE)]),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(PhosphorIconsFill.sparkle, size: 12, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text('Suggest', style: AppText.caption.w(FontWeight.w700).c(AppColors.primary)),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text('${_caption.text.length} / $_captionMax', style: AppText.caption.c(AppColors.textMuted)),
                  ],
                ),
              ),
              TextFormField(
                controller: _caption,
                maxLength: _captionMax,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                style: AppText.bodyMd.copyWith(height: 1.6),
                decoration: const InputDecoration(
                  hintText: 'Highlight location, pricing, amenities and a clear call to action…',
                  counterText: '',
                  fillColor: Color(0xFFF7F9FB),
                ),
              ),
              const SizedBox(height: 22),
              const FieldLabel('Suggested Tags'),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: suggestedTags.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final t = suggestedTags[i];
                    return PillChip(
                      label: t,
                      icon: _tagIcon(t),
                      tonal: true,
                      selected: _tags.contains(t),
                      onTap: () => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
                    );
                  },
                ),
              ),
              const SizedBox(height: 34),
              if (canBoost)
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [BoxShadow(color: Color(0x40108A44), blurRadius: 24, offset: Offset(0, 10))],
                  ),
                  child: AppButton(
                    label: 'Save & Boost',
                    icon: PhosphorIconsFill.rocketLaunch,
                    height: 58,
                    loading: _saving,
                    loadingLabel: 'Preparing Campaign...',
                    onPressed: _saveAndBoost,
                  ),
                ),
              if (!canBoost)
                AppButton(label: 'Save changes', icon: PhosphorIconsBold.check, onPressed: _saveDraft),
              if (canBoost) ...[
                const SizedBox(height: 8),
                Center(
                  child: Pressable(
                    onTap: _saveDraft,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_editing ? 'Save changes only' : 'Save as draft',
                          style: AppText.labelMd.w(FontWeight.w600).c(AppColors.textSecondary)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  IconData _tagIcon(String t) => switch (t) {
        'Hot Listing' => PhosphorIconsFill.fire,
        'Bangalore North' => PhosphorIconsRegular.mapPin,
        'Clear Titles' => PhosphorIconsRegular.sealCheck,
        'Farmland' => PhosphorIconsRegular.plant,
        'Gated Community' => PhosphorIconsRegular.shieldCheck,
        'Road Facing' => PhosphorIconsRegular.roadHorizon,
        'Drip Irrigation' => PhosphorIconsRegular.drop,
        _ => PhosphorIconsRegular.tag,
      };
}

class _Preview extends StatelessWidget {
  const _Preview({required this.media, required this.onPlay, required this.onReplace});
  final MediaRef media;
  final VoidCallback onPlay;
  final VoidCallback onReplace;

  @override
  Widget build(BuildContext context) {
    final chip = BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(999));
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MediaView(media),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0x99000000), Color(0x00000000), Color(0x40000000)],
                ),
              ),
            ),
            Center(
              child: Pressable(
                onTap: onPlay,
                scale: 0.9,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
                  ),
                  child: Icon(media.isVideo ? PhosphorIconsFill.play : PhosphorIconsBold.arrowsOut,
                      color: Colors.white, size: 26),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Pressable(
                onTap: onReplace,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: chip,
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsBold.arrowsClockwise, size: 12, color: Colors.white),
                      const SizedBox(width: 5),
                      Text('Replace', style: AppText.caption.w(FontWeight.w600).c(Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: chip,
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(color: Color(0xFF34D399), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Text('Ready', style: AppText.caption.w(FontWeight.w600).c(Colors.white)),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: chip,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(media.isVideo ? PhosphorIconsFill.filmStrip : PhosphorIconsFill.image,
                              size: 14, color: const Color(0xFF34D399)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(media.fileName ?? (media.isVideo ? 'video.mp4' : 'photo.jpg'),
                                style: AppText.caption.w(FontWeight.w700).c(Colors.white),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          if (media.sizeBytes != null)
                            Text('  (${Fmt.fileSize(media.sizeBytes!)})',
                                style: AppText.caption.c(Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                  if (media.isVideo && media.durationSec != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: chip,
                      child: Row(
                        children: [
                          const Icon(PhosphorIconsBold.timer, size: 13, color: Colors.white),
                          const SizedBox(width: 5),
                          Text(Fmt.duration(media.durationSec!),
                              style: AppText.caption.w(FontWeight.w700).c(Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
