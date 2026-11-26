
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../data/models/media.dart';
import '../../widgets/buttons.dart';
import '../../widgets/media_view.dart';
import '../../widgets/pressable.dart';

/// Full-screen viewer: pinch-zoom for photos, playback for local videos.
class MediaPreviewScreen extends StatefulWidget {
  const MediaPreviewScreen({super.key, required this.media, this.title});
  final MediaRef media;
  final String? title;

  @override
  State<MediaPreviewScreen> createState() => _MediaPreviewScreenState();
}

class _MediaPreviewScreenState extends State<MediaPreviewScreen> {
  VideoPlayerController? _video;

  @override
  void initState() {
    super.initState();
    final m = widget.media;
    if (m.isVideo && m.isLocal) {
      final c = localVideoController(m.uri);
      if (c != null) {
        _video = c
          ..setLooping(true)
          ..initialize().then((_) {
            if (mounted) {
              setState(() {});
              c.play();
            }
          });
      }
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _video;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: v != null && v.value.isInitialized
                  ? Pressable(
                      scale: 1,
                      onTap: () => setState(() => v.value.isPlaying ? v.pause() : v.play()),
                      child: Center(
                        child: AspectRatio(aspectRatio: v.value.aspectRatio, child: VideoPlayer(v)),
                      ),
                    )
                  : InteractiveViewer(
                      maxScale: 4,
                      child: Center(child: MediaView(widget.media, fit: BoxFit.contain)),
                    ),
            ),
            if (v != null && v.value.isInitialized)
              Positioned(
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).padding.bottom + 24,
                child: ValueListenableBuilder(
                  valueListenable: v,
                  builder: (_, value, _) => Row(
                    children: [
                      CircleIconButton(
                        icon: value.isPlaying ? PhosphorIconsFill.pause : PhosphorIconsFill.play,
                        fg: Colors.white,
                        bg: Colors.white24,
                        onTap: () => value.isPlaying ? v.pause() : v.play(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: VideoProgressIndicator(
                          v,
                          allowScrubbing: true,
                          colors: const VideoProgressColors(
                            playedColor: Colors.white,
                            bufferedColor: Colors.white38,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(Fmt.duration(value.position.inSeconds),
                          style: AppText.caption.c(Colors.white).w(FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            if (widget.media.isVideo && !widget.media.isLocal)
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.of(context).padding.bottom + 32,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(999)),
                    child: Text('Video preview · ${Fmt.duration(widget.media.durationSec ?? 0)}',
                        style: AppText.labelMd.c(Colors.white)),
                  ),
                ),
              ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  CircleIconButton(
                    icon: PhosphorIconsBold.x,
                    fg: Colors.white,
                    bg: Colors.white24,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  if (widget.title != null)
                    Expanded(
                      child: Text(widget.title!,
                          style: AppText.headlineSm.c(Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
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
