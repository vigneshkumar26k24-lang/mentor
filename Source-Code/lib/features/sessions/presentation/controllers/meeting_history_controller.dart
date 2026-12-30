import 'package:flutter/foundation.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

/// Sort options supported on the Meeting History screen.
enum MeetingHistorySort {
  newestFirst,
  oldestFirst,
  mentorAZ;

  String get label => switch (this) {
        MeetingHistorySort.newestFirst => 'Newest First',
        MeetingHistorySort.oldestFirst => 'Oldest First',
        MeetingHistorySort.mentorAZ => 'Mentor A–Z',
      };
}

/// Relative date range filters supported on the Meeting History screen.
enum MeetingDateRangeFilter {
  all,
  last7Days,
  last30Days,
  last90Days;

  String get label => switch (this) {
        MeetingDateRangeFilter.all => 'All Time',
        MeetingDateRangeFilter.last7Days => '7 Days',
        MeetingDateRangeFilter.last30Days => '30 Days',
        MeetingDateRangeFilter.last90Days => '90 Days',
      };

  Duration? get span => switch (this) {
        MeetingDateRangeFilter.all => null,
        MeetingDateRangeFilter.last7Days => const Duration(days: 7),
        MeetingDateRangeFilter.last30Days => const Duration(days: 30),
        MeetingDateRangeFilter.last90Days => const Duration(days: 90),
      };
}

/// Holds search query, status/mentor/date-range filters, and sorting for the
/// Meeting History view while deriving counts and filtered lists purely from
/// the loaded sessions.
class MeetingHistoryController extends ChangeNotifier {
  String _searchQuery = '';
  SessionStatus? _statusFilter;
  String? _mentorFilter;
  MeetingDateRangeFilter _dateRange = MeetingDateRangeFilter.all;
  MeetingHistorySort _sortOrder = MeetingHistorySort.newestFirst;

  String get searchQuery => _searchQuery;
  SessionStatus? get statusFilter => _statusFilter;
  String? get mentorFilter => _mentorFilter;
  MeetingDateRangeFilter get dateRange => _dateRange;
  MeetingHistorySort get sortOrder => _sortOrder;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _statusFilter != null ||
      _mentorFilter != null ||
      _dateRange != MeetingDateRangeFilter.all ||
      _sortOrder != MeetingHistorySort.newestFirst;

  void setSearchQuery(String query) {
    if (_searchQuery == query) {
      return;
    }
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(SessionStatus? status) {
    if (_statusFilter == status) {
      return;
    }
    _statusFilter = status;
    notifyListeners();
  }

  void setMentorFilter(String? mentorName) {
    final normalized =
        (mentorName == null || mentorName.trim().isEmpty) ? null : mentorName;
    if (_mentorFilter == normalized) {
      return;
    }
    _mentorFilter = normalized;
    notifyListeners();
  }

  void setDateRange(MeetingDateRangeFilter range) {
    if (_dateRange == range) {
      return;
    }
    _dateRange = range;
    notifyListeners();
  }

  void setSortOrder(MeetingHistorySort sort) {
    if (_sortOrder == sort) {
      return;
    }
    _sortOrder = sort;
    notifyListeners();
  }

  void clearFilters() {
    if (!hasActiveFilters) {
      return;
    }
    _searchQuery = '';
    _statusFilter = null;
    _mentorFilter = null;
    _dateRange = MeetingDateRangeFilter.all;
    _sortOrder = MeetingHistorySort.newestFirst;
    notifyListeners();
  }

  /// Returns distinct sorted mentor names found in [sessions].
  List<String> availableMentors(List<MentorshipSession> sessions) {
    final names = <String>{
      for (final session in sessions)
        if (session.mentorName.trim().isNotEmpty) session.mentorName.trim(),
    };
    return names.toList()..sort();
  }

  /// Returns counts keyed by [SessionStatus] across all [sessions].
  Map<SessionStatus, int> countsByStatus(List<MentorshipSession> sessions) {
    final counts = <SessionStatus, int>{
      SessionStatus.upcoming: 0,
      SessionStatus.requested: 0,
      SessionStatus.completed: 0,
      SessionStatus.cancelled: 0,
    };
    for (final session in sessions) {
      counts[session.status] = (counts[session.status] ?? 0) + 1;
    }
    return counts;
  }

  /// Filters and sorts [sessions] according to the active search query,
  /// status, mentor, date range, and sort order.
  List<MentorshipSession> apply(
    List<MentorshipSession> sessions, {
    DateTime? nowOverride,
  }) {
    final query = _searchQuery.trim().toLowerCase();
    final now = nowOverride ?? DateTime.now();
    final span = _dateRange.span;
    final lowerBound = span != null ? now.subtract(span) : null;

    final filtered = sessions.where((session) {
      if (_statusFilter != null && session.status != _statusFilter) {
        return false;
      }
      if (_mentorFilter != null &&
          session.mentorName.trim().toLowerCase() !=
              _mentorFilter!.trim().toLowerCase()) {
        return false;
      }
      if (lowerBound != null && session.scheduledAt.isBefore(lowerBound)) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = <String>[
          session.topic,
          session.mentorName,
          session.purpose,
          session.notes,
          session.cancellationReason,
          session.status.label,
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (_sortOrder) {
        MeetingHistorySort.newestFirst =>
          b.scheduledAt.compareTo(a.scheduledAt),
        MeetingHistorySort.oldestFirst =>
          a.scheduledAt.compareTo(b.scheduledAt),
        MeetingHistorySort.mentorAZ => () {
            final mentorCmp = a.mentorName
                .toLowerCase()
                .compareTo(b.mentorName.toLowerCase());
            if (mentorCmp != 0) {
              return mentorCmp;
            }
            return b.scheduledAt.compareTo(a.scheduledAt);
          }(),
      };
    });

    return filtered;
  }
}
