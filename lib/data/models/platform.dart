import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_colors.dart';

enum AdPlatform { instagram, facebook, youtube }

extension AdPlatformX on AdPlatform {
  String get label => switch (this) {
        AdPlatform.instagram => 'Instagram',
        AdPlatform.facebook => 'Facebook',
        AdPlatform.youtube => 'YouTube',
      };

  IconData get icon => switch (this) {
        AdPlatform.instagram => PhosphorIconsBold.instagramLogo,
        AdPlatform.facebook => PhosphorIconsFill.facebookLogo,
        AdPlatform.youtube => PhosphorIconsFill.youtubeLogo,
      };

  Color get color => switch (this) {
        AdPlatform.instagram => AppColors.instagram,
        AdPlatform.facebook => AppColors.facebook,
        AdPlatform.youtube => AppColors.youtube,
      };

  Gradient get gradient => switch (this) {
        AdPlatform.instagram => AppColors.instagramGradient,
        AdPlatform.facebook =>
          const LinearGradient(colors: [AppColors.facebook, AppColors.facebook]),
        AdPlatform.youtube =>
          const LinearGradient(colors: [AppColors.youtube, AppColors.youtube]),
      };

  /// Small dot colour used in filter chips.
  Color get dot => switch (this) {
        AdPlatform.instagram => const Color(0xFFEC4899),
        AdPlatform.facebook => const Color(0xFF2563EB),
        AdPlatform.youtube => AppColors.youtube,
      };
}

/// Human label for a set of placements: "Meta Network", "Instagram Reel", ...
String placementLabel(Set<AdPlatform> p) {
  if (p.isEmpty) return 'No placements';
  if (p.length == 3) return 'All Networks';
  if (p.containsAll({AdPlatform.instagram, AdPlatform.facebook}) && p.length == 2) {
    return 'Meta Network';
  }
  if (p.length == 1) {
    return switch (p.first) {
      AdPlatform.instagram => 'Instagram Reel',
      AdPlatform.facebook => 'Facebook Feed',
      AdPlatform.youtube => 'YouTube Shorts',
    };
  }
  return p.map((e) => e.label).join(' + ');
}

/// A connected social account the user can publish to.
class SocialAccount {
  SocialAccount({required this.platform, this.handle, this.connected = false});

  final AdPlatform platform;
  String? handle;
  bool connected;

  Map<String, dynamic> toJson() =>
      {'platform': platform.name, 'handle': handle, 'connected': connected};

  factory SocialAccount.fromJson(Map<String, dynamic> j) => SocialAccount(
        platform: AdPlatform.values.byName(j['platform'] as String),
        handle: j['handle'] as String?,
        connected: j['connected'] as bool? ?? false,
      );
}
