import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'platform.dart';

enum LeadStatus { newLead, hot, warm, cold, booked, lost }

extension LeadStatusX on LeadStatus {
  String get label => switch (this) {
        LeadStatus.newLead => 'New',
        LeadStatus.hot => 'Hot',
        LeadStatus.warm => 'Warm',
        LeadStatus.cold => 'Cold',
        LeadStatus.booked => 'Booked',
        LeadStatus.lost => 'Lost',
      };

  String get description => switch (this) {
        LeadStatus.newLead => 'Just arrived, not contacted yet',
        LeadStatus.hot => 'Ready to visit or buy soon',
        LeadStatus.warm => 'Interested, needs follow-up',
        LeadStatus.cold => 'Low intent right now',
        LeadStatus.booked => 'Site visit or plot booked',
        LeadStatus.lost => 'Not interested / unreachable',
      };

  Color get bg => switch (this) {
        LeadStatus.newLead => const Color(0xFFE6F7EC),
        LeadStatus.hot => AppColors.hotTint,
        LeadStatus.warm => const Color(0xFFFFF1E6),
        LeadStatus.cold => AppColors.coldTint,
        LeadStatus.booked => const Color(0xFFD1FAE5),
        LeadStatus.lost => const Color(0xFFF1F2F4),
      };

  Color get fg => switch (this) {
        LeadStatus.newLead => AppColors.primaryBright,
        LeadStatus.hot => AppColors.hotText,
        LeadStatus.warm => const Color(0xFFEA580C),
        LeadStatus.cold => AppColors.coldText,
        LeadStatus.booked => const Color(0xFF047857),
        LeadStatus.lost => AppColors.textMuted,
      };
}

enum ActivityType { created, called, whatsapp, note, status, edited }

class LeadActivity {
  LeadActivity({required this.type, required this.at, this.text});

  final ActivityType type;
  final DateTime at;
  final String? text;

  Map<String, dynamic> toJson() => {'type': type.name, 'at': at.toIso8601String(), 'text': text};

  factory LeadActivity.fromJson(Map<String, dynamic> j) => LeadActivity(
        type: ActivityType.values.byName(j['type'] as String),
        at: DateTime.parse(j['at'] as String),
        text: j['text'] as String?,
      );
}

class Lead {
  Lead({
    required this.id,
    required this.name,
    required this.phone,
    required this.createdAt,
    required this.platform,
    this.uploadId,
    this.sourceTitle,
    this.status = LeadStatus.newLead,
    this.budget = '',
    this.preference = '',
    this.location = '',
    this.notes = '',
    this.seen = false,
    List<LeadActivity>? activity,
  }) : activity = activity ?? [];

  final String id;
  String name;
  String phone;
  DateTime createdAt;
  AdPlatform platform;
  String? uploadId;

  /// Kept so a lead still shows its source even if the ad gets deleted.
  String? sourceTitle;
  LeadStatus status;
  String budget;
  String preference;
  String location;
  String notes;
  bool seen;
  List<LeadActivity> activity;

  DateTime? get lastContactedAt {
    final c = activity
        .where((a) => a.type == ActivityType.called || a.type == ActivityType.whatsapp)
        .toList();
    if (c.isEmpty) return null;
    c.sort((a, b) => b.at.compareTo(a.at));
    return c.first.at;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'createdAt': createdAt.toIso8601String(),
        'platform': platform.name,
        'uploadId': uploadId,
        'sourceTitle': sourceTitle,
        'status': status.name,
        'budget': budget,
        'preference': preference,
        'location': location,
        'notes': notes,
        'seen': seen,
        'activity': activity.map((a) => a.toJson()).toList(),
      };

  factory Lead.fromJson(Map<String, dynamic> j) => Lead(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        platform: AdPlatform.values.byName(j['platform'] as String),
        uploadId: j['uploadId'] as String?,
        sourceTitle: j['sourceTitle'] as String?,
        status: LeadStatus.values.byName(j['status'] as String),
        budget: j['budget'] as String? ?? '',
        preference: j['preference'] as String? ?? '',
        location: j['location'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        seen: j['seen'] as bool? ?? true,
        activity: (j['activity'] as List? ?? [])
            .map((e) => LeadActivity.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}
