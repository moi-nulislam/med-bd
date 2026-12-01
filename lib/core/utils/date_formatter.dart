// lib/core/utils/date_formatter.dart
import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final _time = DateFormat('h:mm a');
  static final _date = DateFormat('MMM dd, yyyy');
  static final _dateShort = DateFormat('MMM dd');
  static final _dateTime = DateFormat('MMM dd, yyyy • h:mm a');
  static final _dayFull = DateFormat('EEEE, MMMM d');
  static final _monthYear = DateFormat('MMMM yyyy');
  static final _iso = DateFormat('yyyy-MM-dd');

  static String time(DateTime dt) => _time.format(dt.toLocal());
  static String date(DateTime dt) => _date.format(dt.toLocal());
  static String dateShort(DateTime dt) => _dateShort.format(dt.toLocal());
  static String dateTime(DateTime dt) => _dateTime.format(dt.toLocal());
  static String dayFull(DateTime dt) => _dayFull.format(dt.toLocal());
  static String monthYear(DateTime dt) => _monthYear.format(dt.toLocal());
  static String toIso(DateTime dt) => _iso.format(dt);

  /// "Today", "Tomorrow", "Yesterday", or "Nov 11"
  static String relative(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return dateShort(dt);
  }

  /// "5 minutes ago", "2 hours ago", "Nov 02"
  static String timeAgo(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return dateShort(dt);
  }

  /// Formats duration as "1h 30m"
  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}
