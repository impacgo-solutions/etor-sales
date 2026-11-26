import 'dart:math' as math;

import 'media.dart';
import 'platform.dart';

enum UploadStatus { draft, live, paused, ended }

extension UploadStatusX on UploadStatus {
  String get label => switch (this) {
        UploadStatus.draft => 'Draft',
        UploadStatus.live => 'Live',
        UploadStatus.paused => 'Paused',
        UploadStatus.ended => 'Ended',
      };
}

/// An uploaded ad creative + its campaign configuration.
class Upload {
  Upload({
    required this.id,
    required this.title,
    required this.caption,
    required this.media,
    required this.createdAt,
    required this.updatedAt,
    this.tags = const [],
    this.status = UploadStatus.draft,
    Set<AdPlatform>? platforms,
    this.budgetPerDay = 1000,
    this.days = 7,
    this.startedAt,
    this.spentBeforeStart = 0,
    this.pausedSpend,
    this.audience = 'Farmland & Farmhouse investors',
  }) : platforms = platforms ?? {AdPlatform.instagram, AdPlatform.facebook};

  final String id;
  String title;
  String caption;
  MediaRef media;
  List<String> tags;
  UploadStatus status;
  Set<AdPlatform> platforms;
  int budgetPerDay;
  int days;
  DateTime createdAt;
  DateTime updatedAt;
  DateTime? startedAt;
  String audience;

  /// Spend accumulated by previous (finished) runs of this campaign.
  double spentBeforeStart;

  /// Frozen spend of the current run while paused.
  double? pausedSpend;

  int get totalBudget => budgetPerDay * days;

  DateTime? get endsAt => startedAt?.add(Duration(days: days));

  /// Fractional days elapsed in the current run, clamped to [0, days].
  double elapsedDays([DateTime? now]) {
    if (startedAt == null) return 0;
    final n = now ?? DateTime.now();
    final d = n.difference(startedAt!).inMinutes / (60 * 24);
    return d.clamp(0, days.toDouble()).toDouble();
  }

  double get progress => days == 0 ? 0 : elapsedDays() / days;

  /// Spend of the current run.
  double get currentRunSpend {
    if (status == UploadStatus.paused && pausedSpend != null) return pausedSpend!;
    if (status == UploadStatus.live || status == UploadStatus.ended) {
      return elapsedDays() * budgetPerDay;
    }
    return 0;
  }

  double get totalSpent => spentBeforeStart + currentRunSpend;

  int get dayNumber => math.min(days, elapsedDays().floor() + 1);

  bool get isRunning => status == UploadStatus.live;

  Upload copy() => Upload.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'caption': caption,
        'media': media.toJson(),
        'tags': tags,
        'status': status.name,
        'platforms': platforms.map((e) => e.name).toList(),
        'budgetPerDay': budgetPerDay,
        'days': days,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'startedAt': startedAt?.toIso8601String(),
        'spentBeforeStart': spentBeforeStart,
        'pausedSpend': pausedSpend,
        'audience': audience,
      };

  factory Upload.fromJson(Map<String, dynamic> j) => Upload(
        id: j['id'] as String,
        title: j['title'] as String,
        caption: j['caption'] as String? ?? '',
        media: MediaRef.fromJson((j['media'] as Map).cast<String, dynamic>()),
        tags: (j['tags'] as List? ?? []).cast<String>(),
        status: UploadStatus.values.byName(j['status'] as String),
        platforms: (j['platforms'] as List? ?? [])
            .map((e) => AdPlatform.values.byName(e as String))
            .toSet(),
        budgetPerDay: j['budgetPerDay'] as int? ?? 1000,
        days: j['days'] as int? ?? 7,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        startedAt: j['startedAt'] == null ? null : DateTime.parse(j['startedAt'] as String),
        spentBeforeStart: (j['spentBeforeStart'] as num? ?? 0).toDouble(),
        pausedSpend: (j['pausedSpend'] as num?)?.toDouble(),
        audience: j['audience'] as String? ?? 'Farmland & Farmhouse investors',
      );
}
