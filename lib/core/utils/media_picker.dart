import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';

import '../../data/models/media.dart';
import '../../widgets/sheets.dart';
import '../../widgets/toast.dart';
import '../theme/app_colors.dart';

/// Picks photos/videos, validates them (≤ 200 MB) and copies them into the
/// app's documents folder so they survive OS temp-file cleanup.
abstract final class MediaPicker {
  static const maxBytes = 200 * 1024 * 1024;
  static final _picker = ImagePicker();
  static const _videoExt = {'mp4', 'mov', 'm4v', '3gp', 'webm', 'mkv', 'avi'};

  static Future<MediaRef?> fromGallery() async {
    try {
      final f = await _picker.pickMedia(imageQuality: 90);
      if (f == null) return null;
      return _process(f, isVideo: _isVideo(f.path));
    } catch (e) {
      _fail();
      return null;
    }
  }

  static Future<MediaRef?> photoFromCamera() async {
    try {
      final f = await _picker.pickImage(source: ImageSource.camera, imageQuality: 90);
      if (f == null) return null;
      return _process(f, isVideo: false);
    } catch (_) {
      _fail();
      return null;
    }
  }

  static Future<MediaRef?> videoFromCamera() async {
    try {
      final f = await _picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(minutes: 3));
      if (f == null) return null;
      return _process(f, isVideo: true);
    } catch (_) {
      _fail();
      return null;
    }
  }

  /// Lets the user choose between taking a photo or recording a video.
  static Future<MediaRef?> cameraSheet(BuildContext context) async {
    String? choice;
    await showActionSheet(
      context,
      title: 'Use camera',
      actions: [
        SheetAction(
          icon: PhosphorIconsDuotone.videoCamera,
          label: 'Record video',
          subtitle: '30–60s plot tours convert best',
          onTap: () => choice = 'video',
        ),
        SheetAction(
          icon: PhosphorIconsDuotone.camera,
          label: 'Take photo',
          onTap: () => choice = 'photo',
        ),
      ],
    );
    return switch (choice) {
      'video' => videoFromCamera(),
      'photo' => photoFromCamera(),
      _ => null,
    };
  }

  static bool _isVideo(String path) => _videoExt.contains(path.split('.').last.toLowerCase());

  static Future<MediaRef?> _process(XFile f, {required bool isVideo}) async {
    try {
      final size = await f.length();
      if (size > maxBytes) {
        Toast.show('File is larger than 200 MB — please trim or compress it',
            icon: PhosphorIconsFill.warningCircle, iconColor: AppColors.warm);
        return null;
      }
      if (kIsWeb) {
        // Browsers give a blob: URL; there's no app folder to copy it into.
        final name = f.name.isNotEmpty ? f.name : f.path;
        final video = isVideo || _isVideo(name) || (f.mimeType?.startsWith('video/') ?? false);
        int? duration;
        if (video) {
          final c = VideoPlayerController.networkUrl(Uri.parse(f.path));
          try {
            await c.initialize();
            duration = c.value.duration.inSeconds;
          } catch (_) {
          } finally {
            await c.dispose();
          }
        }
        return MediaRef(
          uri: f.path,
          isVideo: video,
          isLocal: true,
          durationSec: duration,
          fileName: f.name,
          sizeBytes: size,
        );
      }
      final dir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory('${dir.path}/media');
      if (!mediaDir.existsSync()) mediaDir.createSync(recursive: true);
      final ext = f.path.split('.').last.toLowerCase();
      final dest = '${mediaDir.path}/${const Uuid().v4()}.$ext';
      await File(f.path).copy(dest);

      int? duration;
      if (isVideo) {
        final c = VideoPlayerController.file(File(dest));
        try {
          await c.initialize();
          duration = c.value.duration.inSeconds;
        } catch (_) {
        } finally {
          await c.dispose();
        }
      }
      return MediaRef(
        uri: dest,
        isVideo: isVideo,
        isLocal: true,
        durationSec: duration,
        fileName: f.name,
        sizeBytes: size,
      );
    } catch (_) {
      _fail();
      return null;
    }
  }

  static void _fail() => Toast.show('Couldn\'t access media. Check app permissions.',
      icon: PhosphorIconsFill.warningCircle, iconColor: AppColors.warm);
}
