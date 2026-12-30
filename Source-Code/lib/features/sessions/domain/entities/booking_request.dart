/// Input payload submitted by a user requesting a mentor meeting.
class BookingRequest {
  const BookingRequest({
    required this.mentorId,
    required this.mentorName,
    required this.menteeId,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.purpose,
    this.topic = '',
  });

  final String mentorId;
  final String mentorName;
  final String menteeId;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String purpose;
  final String topic;

  /// Returns an explicit [topic] when supplied, or a concise title derived
  /// from the first line of [purpose].
  String get resolvedTopic {
    final trimmedTopic = topic.trim();
    if (trimmedTopic.isNotEmpty) {
      return trimmedTopic;
    }
    final firstLine = purpose.trim().split('\n').first.trim();
    if (firstLine.length <= 56) {
      return firstLine;
    }
    return '${firstLine.substring(0, 53).trimRight()}...';
  }
}

/// Pure utilities for deterministic slot locking and overlap prevention.
///
/// Each mentor's calendar is divided into UTC 30-minute reservation blocks so
/// concurrent bookings (including overlapping durations such as 45- or 60-min
/// sessions) map onto the exact same Firestore `/bookingSlots/{slotId}` keys
/// regardless of user timezone.
abstract final class BookingSlotUtils {
  static const int blockMinutes = 30;
  static const List<int> availableDurations = <int>[30, 45, 60];
  static const int minPurposeLength = 5;
  static const int maxPurposeLength = 500;

  /// Floors [dateTime] in UTC down to the nearest [blockMinutes] boundary.
  static DateTime normalizeBlockStartUtc(DateTime dateTime) {
    final utc = dateTime.toUtc();
    final flooredMinute = (utc.minute ~/ blockMinutes) * blockMinutes;
    return DateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      flooredMinute,
    );
  }

  /// Deterministic document ID for a single 30-minute reservation block.
  static String slotIdForBlock(String mentorId, DateTime blockStart) {
    final utc = normalizeBlockStartUtc(blockStart);
    final sanitizedMentorId =
        mentorId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    final hh = utc.hour.toString().padLeft(2, '0');
    final mm = utc.minute.toString().padLeft(2, '0');
    return '${sanitizedMentorId}_$y$m${d}_$hh$mm';
  }

  /// Returns every distinct block start (in UTC) touched by the interval
  /// `[scheduledAt, scheduledAt + durationMinutes)`.
  static List<DateTime> blockStartsFor(
    DateTime scheduledAt,
    int durationMinutes,
  ) {
    final startUtc = scheduledAt.toUtc();
    final endUtc = startUtc.add(Duration(minutes: durationMinutes));
    var cursor = normalizeBlockStartUtc(startUtc);
    final blocks = <DateTime>[];

    while (cursor.isBefore(endUtc)) {
      blocks.add(cursor);
      cursor = cursor.add(const Duration(minutes: blockMinutes));
    }
    return blocks;
  }

  /// Returns all deterministic Firestore reservation IDs required to book
  /// `[scheduledAt, scheduledAt + durationMinutes)` for [mentorId].
  static List<String> slotIdsFor(
    String mentorId,
    DateTime scheduledAt,
    int durationMinutes,
  ) {
    return blockStartsFor(scheduledAt, durationMinutes)
        .map((blockStart) => slotIdForBlock(mentorId, blockStart))
        .toList(growable: false);
  }

  /// Returns `true` when two meeting intervals overlap in time.
  static bool hasOverlap(
    DateTime startA,
    int durationMinutesA,
    DateTime startB,
    int durationMinutesB,
  ) {
    final aStart = startA.toUtc();
    final aEnd = aStart.add(Duration(minutes: durationMinutesA));
    final bStart = startB.toUtc();
    final bEnd = bStart.add(Duration(minutes: durationMinutesB));
    return aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
  }

  /// Returns `true` if any required block for `[scheduledAt, durationMinutes)`
  /// already exists in [bookedSlotIds].
  static bool isSlotBlocked({
    required String mentorId,
    required DateTime scheduledAt,
    required int durationMinutes,
    required Set<String> bookedSlotIds,
  }) {
    final requiredIds = slotIdsFor(mentorId, scheduledAt, durationMinutes);
    return requiredIds.any(bookedSlotIds.contains);
  }

  /// Generates local candidate meeting start times for [date].
  static List<DateTime> generateDailyTimeSlots(
    DateTime date, {
    int startHour = 9,
    int endHour = 20,
    int stepMinutes = blockMinutes,
  }) {
    final slots = <DateTime>[];
    var cursor = DateTime(date.year, date.month, date.day, startHour, 0);
    final end = DateTime(date.year, date.month, date.day, endHour, 0);

    while (cursor.isBefore(end)) {
      slots.add(cursor);
      cursor = cursor.add(Duration(minutes: stepMinutes));
    }
    return slots;
  }

  /// Returns a local date-only [DateTime] stripped of time components.
  static DateTime dateOnly(DateTime dateTime) {
    return DateTime(dateTime.year, dateTime.month, dateTime.day);
  }
}
