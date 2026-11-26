import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:video_player/video_player.dart';

import '../data/models/media.dart';
import '../data/seed.dart';

/// Renders any [MediaRef]: remote image, local image, or the first frame of a
/// local video. Falls back to a branded gradient when unavailable/offline.
class MediaView extends StatelessWidget {
  const MediaView(this.media, {super.key, this.fit = BoxFit.cover});
  final MediaRef media;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (media.isLocal) {
      if (media.isVideo) return _VideoFrame(path: media.uri, fit: fit);
      if (kIsWeb) {
        return Image.network(
          media.uri,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, _, _) => const MediaFallback(),
        );
      }
      return Image.file(
        File(media.uri),
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => const MediaFallback(),
      );
    }
    final asset = SampleMedia.assetFor(media.uri);
    if (asset != null) {
      return Image.asset(
        asset,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 1200,
        errorBuilder: (_, _, _) => MediaFallback(isVideo: media.isVideo),
      );
    }
    return CachedNetworkImage(
      imageUrl: media.uri,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, _) => const MediaFallback(shimmer: true),
      errorWidget: (_, _, _) => MediaFallback(isVideo: media.isVideo),
    );
  }
}

class MediaFallback extends StatelessWidget {
  const MediaFallback({super.key, this.isVideo = false, this.shimmer = false});
  final bool isVideo;
  final bool shimmer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCFE9D8), Color(0xFF8CC7A1), Color(0xFF3E8E5E)],
        ),
      ),
      alignment: Alignment.center,
      child: shimmer
          ? null
          : Icon(isVideo ? PhosphorIconsDuotone.filmStrip : PhosphorIconsDuotone.plant,
              size: 36, color: Colors.white.withValues(alpha: 0.85)),
    );
  }
}

class _VideoFrame extends StatefulWidget {
  const _VideoFrame({required this.path, required this.fit});
  final String path;
  final BoxFit fit;

  @override
  State<_VideoFrame> createState() => _VideoFrameState();
}

class _VideoFrameState extends State<_VideoFrame> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final c = localVideoController(widget.path);
    if (c == null) {
      _failed = true;
      return;
    }
    _c = c
      ..initialize().then((_) {
        if (mounted) setState(() {});
      }).catchError((_) {
        if (mounted) setState(() => _failed = true);
      });
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_failed || c == null) return const MediaFallback(isVideo: true);
    if (!c.value.isInitialized) return const MediaFallback(isVideo: true, shimmer: true);
    return ClipRect(
      child: FittedBox(
        fit: widget.fit,
        child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
      ),
    );
  }
}

/// Video player for media the user picked. On the web this is a blob: URL from
/// the browser; on Android/iOS it's a file in the app's documents folder.
/// Returns null when the file no longer exists.
VideoPlayerController? localVideoController(String uri) {
  if (kIsWeb) return VideoPlayerController.networkUrl(Uri.parse(uri));
  final file = File(uri);
  if (!file.existsSync()) return null;
  return VideoPlayerController.file(file);
}
