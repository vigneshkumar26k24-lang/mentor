/// Lightweight date & time formatting utilities (no extra locale packages).
abstract final class DateFormatter {
  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String shortDate(DateTime dateTime) {
    final month = _months[dateTime.month - 1];
    return '$month ${dateTime.day}, ${dateTime.year}';
  }

  static String time12Hour(DateTime dateTime) {
    final hour24 = dateTime.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  static String dateAndTime(DateTime dateTime) {
    return '${shortDate(dateTime)} • ${time12Hour(dateTime)}';
  }
}
