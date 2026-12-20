import 'package:intl/intl.dart';

/// Date formatting and time-of-day greeting utilities.
abstract final class AppDateUtils {
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String formatFullDate(DateTime date) =>
      DateFormat('EEEE, MMM d').format(date);

  static String formatShortDate(DateTime date) =>
      DateFormat('MMM d, y').format(date);

  static String formatTime(DateTime date) => DateFormat('h:mm a').format(date);

  static String formatDateTime(DateTime date) =>
      DateFormat('MMM d, y • h:mm a').format(date);

  static String formatDayShort(DateTime date) => DateFormat('E').format(date);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  static String dayKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-$month-$day';
  }

  static DateTime? parseDay(String? value) {
    if (value == null) return null;
    final date = DateTime.tryParse(value);
    return date != null && dayKey(date) == value ? dateOnly(date) : null;
  }

  static DateTime entryTime(DateTime day) {
    final now = DateTime.now();
    return isSameDay(now, day)
        ? now
        : DateTime(day.year, day.month, day.day, 12);
  }
}
