import 'package:intl/intl.dart';

abstract final class Fmt {
  static final _inr = NumberFormat.decimalPattern('en_IN');

  /// ₹1,000
  static String inr(num v) => '₹${_inr.format(v.round())}';

  /// ₹42K / ₹1.2L / ₹3.4Cr — compact Indian notation for stat tiles.
  static String inrCompact(num v) {
    final n = v.abs();
    String out;
    if (n >= 10000000) {
      out = '${_trim(n / 10000000)}Cr';
    } else if (n >= 100000) {
      out = '${_trim(n / 100000)}L';
    } else if (n >= 1000) {
      out = '${_trim(n / 1000)}K';
    } else {
      out = n.round().toString();
    }
    return '${v < 0 ? '-' : ''}₹$out';
  }

  static String _trim(num v) {
    final s = v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  static String duration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  static String fileSize(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).round()} MB';
    if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
    return '$bytes B';
  }

  /// "5 min ago", "2 hours ago", "Yesterday", "Oct 14"
  static String timeAgo(DateTime t, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final d = n.difference(t);
    if (d.inSeconds < 45) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} ${d.inHours == 1 ? 'hour' : 'hours'} ago';
    if (d.inDays == 1 || _isYesterday(t, n)) return 'Yesterday';
    if (d.inDays < 7) return '${d.inDays} days ago';
    return DateFormat('MMM d').format(t);
  }

  /// "Today, 10:42 AM" / "Yesterday, 4:30 PM" / "Oct 14, 11:15 AM"
  static String dayTime(DateTime t, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final time = DateFormat('h:mm a').format(t);
    if (_sameDay(t, n)) return 'Today, $time';
    if (_isYesterday(t, n)) return 'Yesterday, $time';
    if (t.year == n.year) return '${DateFormat('MMM d').format(t)}, $time';
    return '${DateFormat('MMM d, y').format(t)}, $time';
  }

  static String shortDate(DateTime t) => DateFormat('MMM d').format(t);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool _isYesterday(DateTime t, DateTime n) =>
      _sameDay(t, n.subtract(const Duration(days: 1)));

  static bool isToday(DateTime t) => _sameDay(t, DateTime.now());

  /// Formats a 10-digit Indian mobile as "+91 98450 12849".
  static String phone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final local = digits.length > 10 ? digits.substring(digits.length - 10) : digits;
    if (local.length != 10) return raw;
    return '+91 ${local.substring(0, 5)} ${local.substring(5)}';
  }

  static String phoneDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '91$digits';
    return digits;
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  static String firstName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }

  static String greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
