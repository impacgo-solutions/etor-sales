/// A reference to a photo or video — either a local file picked by the user
/// or a remote URL (seed/sample content).
class MediaRef {
  const MediaRef({
    required this.uri,
    required this.isVideo,
    this.isLocal = false,
    this.durationSec,
    this.fileName,
    this.sizeBytes,
  });

  final String uri;
  final bool isVideo;
  final bool isLocal;
  final int? durationSec;
  final String? fileName;
  final int? sizeBytes;

  MediaRef copyWith({int? durationSec, int? sizeBytes, String? fileName}) => MediaRef(
        uri: uri,
        isVideo: isVideo,
        isLocal: isLocal,
        durationSec: durationSec ?? this.durationSec,
        fileName: fileName ?? this.fileName,
        sizeBytes: sizeBytes ?? this.sizeBytes,
      );

  Map<String, dynamic> toJson() => {
        'uri': uri,
        'isVideo': isVideo,
        'isLocal': isLocal,
        'durationSec': durationSec,
        'fileName': fileName,
        'sizeBytes': sizeBytes,
      };

  factory MediaRef.fromJson(Map<String, dynamic> j) => MediaRef(
        uri: j['uri'] as String,
        isVideo: j['isVideo'] as bool? ?? false,
        isLocal: j['isLocal'] as bool? ?? false,
        durationSec: j['durationSec'] as int?,
        fileName: j['fileName'] as String?,
        sizeBytes: j['sizeBytes'] as int?,
      );

  @override
  bool operator ==(Object other) => other is MediaRef && other.uri == uri;

  @override
  int get hashCode => uri.hashCode;
}
