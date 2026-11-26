import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/utils/media_picker.dart';
import '../../data/models/media.dart';
import '../../data/seed.dart';
import '../../state/app_state.dart';
import '../../widgets/buttons.dart';
import '../../widgets/common.dart';
import '../../widgets/media_view.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import '../media/media_preview_screen.dart';
import 'upload_details_screen.dart';

/// Step 1 of the upload flow: choose a photo or video.
///
/// One clear path — pick → preview → Next. Tips are optional and dismissible.
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  MediaRef? _selected;
  bool _picking = false;

  List<MediaRef> _recents(AppState s) {
    final list = [...s.recentMedia];
    for (final m in SampleMedia.recents) {
      if (!list.contains(m)) list.add(m);
    }
    return list;
  }

  void _select(MediaRef? m) {
    HapticFeedback.selectionClick();
    setState(() => _selected = m);
  }

  Future<void> _pick(Future<MediaRef?> Function() picker) async {
    if (_picking) return;
    setState(() => _picking = true);
    final m = await picker();
    if (!mounted) return;
    setState(() => _picking = false);
    if (m != null) {
      context.read<AppState>().addRecentMedia(m);
      _select(m);
    }
  }

  void _next() {
    if (_selected == null) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => UploadDetailsScreen(media: _selected)));
  }

  void _hideTips(AppState s) {
    s.setShowUploadTips(false);
    Toast.show(
      'Tips hidden · turn on again in Profile',
      icon: PhosphorIconsFill.eyeSlash,
      actionLabel: 'Undo',
      onAction: () => s.setShowUploadTips(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final recents = _recents(s);
    final bottom = MediaQuery.of(context).padding.bottom;
    final selected = _selected;

    return Scaffold(
      appBar: AppBar(
        leading: CircleIconButton(
          icon: PhosphorIconsBold.x,
          tooltip: 'Close',
          onTap: () => Navigator.pop(context),
        ),
        title: const Text('New Upload'),
      ),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, 4, 16, bottom + 110),
            children: [
              // ---------------- step hint
              Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 14),
                child: Text(
                  selected == null ? 'Choose a photo or video of your property' : 'Looks great! Continue to add details',
                  style: AppText.labelMd.c(AppColors.textSecondary),
                ),
              ),
              // ---------------- drop zone / preview
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(a), child: c),
                ),
                child: selected == null
                    ? _DropZone(key: const ValueKey('drop'), loading: _picking, onTap: () => _pick(MediaPicker.fromGallery))
                    : _SelectedPreview(
                        key: ValueKey(selected.uri),
                        media: selected,
                        onOpen: () => Navigator.of(context).push(MaterialPageRoute(
                          fullscreenDialog: true,
                          builder: (_) => MediaPreviewScreen(media: selected),
                        )),
                        onChange: () => _pick(MediaPicker.fromGallery),
                        onRemove: () => _select(null),
                      ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SourceButton(
                      icon: PhosphorIconsFill.images,
                      label: 'Gallery',
                      onTap: () => _pick(MediaPicker.fromGallery),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SourceButton(
                      icon: PhosphorIconsFill.camera,
                      label: 'Camera',
                      onTap: () => _pick(() => MediaPicker.cameraSheet(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              // ---------------- recents strip
              Row(
                children: [
                  Text('Recent', style: AppText.headlineSm.w(FontWeight.w700)),
                  const Spacer(),
                  if (recents.length > 4)
                    Pressable(
                      onTap: () => _viewAll(context, recents),
                      child: Text('See all', style: AppText.labelMd.w(FontWeight.w600).c(AppColors.primary)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: recents.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => SizedBox(
                    width: 96,
                    child: _MediaTile(
                      media: recents[i],
                      selected: selected == recents[i],
                      onTap: () => _select(selected == recents[i] ? null : recents[i]),
                    ),
                  ),
                ),
              ),
              // ---------------- optional tips (dismissible)
              AnimatedSize(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: s.showUploadTips
                    ? Padding(
                        padding: const EdgeInsets.only(top: 26),
                        child: _TipsCard(onClose: () => _hideTips(s)),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
          // ---------------- floating next bar
          AnimatedPositioned(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            left: 16,
            right: 16,
            bottom: selected == null ? -120 : bottom + 16,
            child: Pressable(
              onTap: _next,
              scale: 0.98,
              child: Container(
                height: 58,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [BoxShadow(color: Color(0x59006B32), blurRadius: 24, offset: Offset(0, 10))],
                ),
                child: Row(
                  children: [
                    Icon(selected?.isVideo ?? true ? PhosphorIconsFill.videoCamera : PhosphorIconsFill.image,
                        size: 18, color: Colors.white70),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(selected?.isVideo ?? true ? '1 video' : '1 photo',
                          style: AppText.labelMd.c(Colors.white.withValues(alpha: 0.85)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    Flexible(
                      flex: 3,
                      child: Text('Next: Add Details',
                          style: AppText.bodyLg.w(FontWeight.w700).c(Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right),
                    ),
                    const SizedBox(width: 8),
                    const Icon(PhosphorIconsBold.arrowRight, size: 18, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _viewAll(BuildContext context, List<MediaRef> recents) {
    showAppSheet(
      context,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.7,
        child: Column(
          children: [
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Text('Recent media', style: AppText.headlineMd),
                  const Spacer(),
                  Text('${recents.length} items', style: AppText.labelMd.c(AppColors.textSecondary)),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemCount: recents.length,
                itemBuilder: (_, i) => _MediaTile(
                  media: recents[i],
                  selected: _selected == recents[i],
                  onTap: () {
                    _select(recents[i]);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropZone extends StatelessWidget {
  const _DropZone({super.key, required this.onTap, required this.loading});
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: CustomPaint(
          painter: _DashedBorder(),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF0FBF4), Color(0xFFE6F7EC)],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [BoxShadow(color: Color(0x1A006B32), blurRadius: 20, offset: Offset(0, 8))],
                  ),
                  child: loading
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
                        )
                      : const Icon(PhosphorIconsDuotone.cloudArrowUp, size: 32, color: AppColors.primary)
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .moveY(begin: 0, end: -3, duration: 1200.ms, curve: Curves.easeInOut),
                ),
                const SizedBox(height: 14),
                Text('Tap to select photo or video', style: AppText.headlineSm.w(FontWeight.w700)),
                const SizedBox(height: 4),
                Text('MP4, MOV or JPG · up to 200 MB', style: AppText.labelMd.c(AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Large preview of the chosen media with Change / Remove controls.
class _SelectedPreview extends StatelessWidget {
  const _SelectedPreview({
    super.key,
    required this.media,
    required this.onOpen,
    required this.onChange,
    required this.onRemove,
  });

  final MediaRef media;
  final VoidCallback onOpen;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final glass = BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(999));
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Pressable(scale: 1, onTap: onOpen, child: MediaView(media)),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0x99000000), Color(0x00000000), Color(0x33000000)],
                  ),
                ),
              ),
            ),
            if (media.isVideo)
              Center(
                child: IgnorePointer(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
                    ),
                    child: const Icon(PhosphorIconsFill.play, color: Colors.white, size: 24),
                  ),
                ),
              ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.primaryFixed, borderRadius: BorderRadius.circular(999)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(PhosphorIconsBold.check, size: 12, color: AppColors.onPrimaryFixedVariant),
                    const SizedBox(width: 4),
                    Text('Selected', style: AppText.caption.w(FontWeight.w700).c(AppColors.onPrimaryFixedVariant)),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: CircleIconButton(
                icon: PhosphorIconsBold.x,
                size: 34,
                iconSize: 16,
                fg: Colors.white,
                bg: Colors.black.withValues(alpha: 0.5),
                tooltip: 'Remove',
                onTap: onRemove,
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
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: glass,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(media.isVideo ? PhosphorIconsFill.videoCamera : PhosphorIconsFill.image,
                              size: 13, color: Colors.white),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              media.isVideo ? 'Video · ${Fmt.duration(media.durationSec ?? 0)}' : 'Photo',
                              style: AppText.caption.w(FontWeight.w700).c(Colors.white),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Pressable(
                    onTap: onChange,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          const Icon(PhosphorIconsBold.arrowsClockwise, size: 13, color: AppColors.primary),
                          const SizedBox(width: 5),
                          Text('Change', style: AppText.labelSm.c(AppColors.primary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24));
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = AppColors.primaryBright.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 7), paint);
        d += 12;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 16),
      radius: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.primary, size: 21),
          const SizedBox(width: 10),
          Text(label, style: AppText.bodyLg),
        ],
      ),
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({required this.media, required this.selected, required this.onTap});
  final MediaRef media;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      haptic: false,
      child: AspectRatio(
        aspectRatio: 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 2.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13.5),
            child: Stack(
              fit: StackFit.expand,
              children: [
                MediaView(media),
                if (selected) Container(color: AppColors.primary.withValues(alpha: 0.15)),
                Positioned(
                  left: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(7)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(media.isVideo ? PhosphorIconsFill.videoCamera : PhosphorIconsFill.image,
                            size: 10, color: Colors.white),
                        const SizedBox(width: 3),
                        Text(
                          media.isVideo ? Fmt.duration(media.durationSec ?? 0) : 'Photo',
                          style: AppText.caption.s(10).w(FontWeight.w700).c(Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: AnimatedScale(
                    scale: selected ? 1 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(PhosphorIconsBold.check, size: 11, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Optional, dismissible card: 2 quick tips + 2 high-converting examples.
class _TipsCard extends StatelessWidget {
  const _TipsCard({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final bold = AppText.labelMd.w(FontWeight.w700).c(AppColors.textPrimary);
    Widget tip(List<TextSpan> spans) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(PhosphorIconsFill.checkCircle, size: 17, color: AppColors.primaryBright),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(TextSpan(children: spans), style: AppText.labelMd.c(AppColors.textSecondary)),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.surfaceHigh.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(PhosphorIconsFill.sparkle, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text('Tips for more leads', style: AppText.bodyLg.w(FontWeight.w700))),
              CircleIconButton(
                icon: PhosphorIconsBold.x,
                size: 32,
                iconSize: 15,
                fg: AppColors.textSecondary,
                bg: AppColors.surfaceLow,
                tooltip: 'Hide tips',
                onTap: onClose,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tip([
                  TextSpan(text: '30–60s plot video tours', style: bold),
                  const TextSpan(text: ' get up to 3× more inquiries.'),
                ]),
                tip([
                  const TextSpan(text: 'Show '),
                  TextSpan(text: 'road access', style: bold),
                  const TextSpan(text: ' with wide-angle or drone shots.'),
                ]),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text('TOP PERFORMING EXAMPLES',
                          style: AppText.overline.s(10), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    const Icon(PhosphorIconsBold.trendUp, size: 12, color: AppColors.primary),
                    const SizedBox(width: 3),
                    Text('Top 10%', style: AppText.caption.w(FontWeight.w700).c(AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    Expanded(child: _ExampleTile(asset: SampleMedia.exampleParcel, label: 'Land parcel', icon: PhosphorIconsFill.image)),
                    SizedBox(width: 10),
                    Expanded(child: _ExampleTile(asset: SampleMedia.exampleTour, label: '45s tour', icon: PhosphorIconsFill.videoCamera)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _ExampleTile extends StatelessWidget {
  const _ExampleTile({required this.asset, required this.label, required this.icon});
  final String asset;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final media = MediaRef(uri: asset, isVideo: false);
    return Pressable(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(fullscreenDialog: true, builder: (_) => MediaPreviewScreen(media: media, title: label)),
      ),
      child: AspectRatio(
        aspectRatio: 1.6,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              MediaView(media),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.center,
                    colors: [Color(0xB3000000), Color(0x00000000)],
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 7,
                child: Row(
                  children: [
                    Icon(icon, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(label,
                          style: AppText.caption.w(FontWeight.w700).c(Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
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
