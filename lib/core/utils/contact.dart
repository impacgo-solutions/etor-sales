import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/lead.dart';
import '../../state/app_state.dart';
import '../../widgets/toast.dart';
import '../theme/app_colors.dart';
import 'format.dart';

abstract final class Contact {
  static Future<void> call(AppState state, Lead lead) async {
    final uri = Uri(scheme: 'tel', path: '+${Fmt.phoneDigits(lead.phone)}');
    final ok = await _launch(uri);
    if (ok) {
      state.logContact(lead, ActivityType.called);
    } else {
      await Clipboard.setData(ClipboardData(text: Fmt.phone(lead.phone)));
      Toast.show('Calling isn\'t available here — number copied',
          icon: PhosphorIconsFill.phoneX, iconColor: AppColors.warm);
    }
  }

  static Future<void> whatsapp(AppState state, Lead lead) async {
    final first = Fmt.firstName(lead.name);
    final ad = state.uploadById(lead.uploadId)?.title ?? lead.sourceTitle ?? 'our farmland projects';
    final msg = 'Hi $first, this is ${Fmt.firstName(state.profile.name)} from ${state.profile.company}. '
        'Thanks for your interest in $ad! When would be a good time to share details or plan a site visit?';
    final uri = Uri.parse('https://wa.me/${Fmt.phoneDigits(lead.phone)}?text=${Uri.encodeComponent(msg)}');
    final ok = await _launch(uri);
    if (ok) {
      state.logContact(lead, ActivityType.whatsapp);
    } else {
      Toast.show('WhatsApp couldn\'t be opened', icon: PhosphorIconsFill.warningCircle, iconColor: AppColors.warm);
    }
  }

  static Future<void> copyPhone(Lead lead) async {
    await Clipboard.setData(ClipboardData(text: Fmt.phone(lead.phone)));
    HapticFeedback.selectionClick();
    Toast.show('Copied to clipboard');
  }

  static Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
