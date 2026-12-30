import 'package:flutter/foundation.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';
import 'package:mentorio/features/sessions/domain/usecases/book_meeting_usecase.dart';

/// State controller managing mentor meeting booking selection, real-time
/// conflict detection, validation, and atomic submission.
class BookingController extends ChangeNotifier {
  BookingController({
    required SessionRepository sessionRepository,
    required BookMeetingUseCase bookMeetingUseCase,
    DateTime? initialDate,
  })  : _sessionRepository = sessionRepository,
        _bookMeetingUseCase = bookMeetingUseCase,
        _selectedDate = BookingSlotUtils.dateOnly(
          initialDate ?? DateTime.now().add(const Duration(days: 1)),
        );

  final SessionRepository _sessionRepository;
  final BookMeetingUseCase _bookMeetingUseCase;

  Mentor? _selectedMentor;
  DateTime _selectedDate;
  int _selectedDurationMinutes = BookingSlotUtils.availableDurations.first;
  DateTime? _selectedTimeSlot;
  String _purpose = '';

  Set<String> _bookedSlotIds = <String>{};
  bool _isLoadingSlots = false;
  bool _isSubmitting = false;
  String? _slotsErrorMessage;
  String? _errorMessage;
  bool _isConflictError = false;
  String? _slotNotice;
  MentorshipSession? _lastBookedSession;
  int _slotsRequestToken = 0;
  bool _disposed = false;

  Mentor? get selectedMentor => _selectedMentor;
  DateTime get selectedDate => _selectedDate;
  int get selectedDurationMinutes => _selectedDurationMinutes;
  DateTime? get selectedTimeSlot => _selectedTimeSlot;
  String get purpose => _purpose;
  Set<String> get bookedSlotIds => Set<String>.unmodifiable(_bookedSlotIds);
  bool get isLoadingSlots => _isLoadingSlots;
  bool get isSubmitting => _isSubmitting;
  String? get slotsErrorMessage => _slotsErrorMessage;
  String? get errorMessage => _errorMessage;
  bool get isConflictError => _isConflictError;
  String? get slotNotice => _slotNotice;
  MentorshipSession? get lastBookedSession => _lastBookedSession;

  List<DateTime> get candidateTimeSlots =>
      BookingSlotUtils.generateDailyTimeSlots(_selectedDate);

  bool get canSubmit =>
      _selectedMentor != null &&
      _selectedTimeSlot != null &&
      _purpose.trim().length >= BookingSlotUtils.minPurposeLength &&
      !_isSubmitting &&
      !_isLoadingSlots;

  /// Prepares the booking form for a new request, optionally pre-selecting a
  /// mentor by instance or choosing the first available mentor.
  Future<void> prepareBooking({
    Mentor? initialMentor,
    List<Mentor> mentors = const <Mentor>[],
    DateTime? initialDate,
  }) async {
    _errorMessage = null;
    _isConflictError = false;
    _slotNotice = null;
    _slotsErrorMessage = null;
    _selectedTimeSlot = null;
    _purpose = '';
    _lastBookedSession = null;
    _selectedDurationMinutes = BookingSlotUtils.availableDurations.first;
    _selectedDate = BookingSlotUtils.dateOnly(
      initialDate ?? DateTime.now().add(const Duration(days: 1)),
    );

    if (initialMentor != null) {
      _selectedMentor = initialMentor;
    } else if (_selectedMentor == null && mentors.isNotEmpty) {
      _selectedMentor = mentors.firstWhere(
        (mentor) => mentor.isAvailable,
        orElse: () => mentors.first,
      );
    }

    _notify();
    await refreshBookedSlots();
  }

  Future<void> selectMentor(Mentor mentor) async {
    if (_selectedMentor?.id == mentor.id) {
      return;
    }
    _selectedMentor = mentor;
    _selectedTimeSlot = null;
    _errorMessage = null;
    _isConflictError = false;
    _slotNotice = null;
    _notify();
    await refreshBookedSlots();
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = BookingSlotUtils.dateOnly(date);
    if (_selectedDate == normalized) {
      return;
    }
    _selectedDate = normalized;
    _selectedTimeSlot = null;
    _errorMessage = null;
    _isConflictError = false;
    _slotNotice = null;
    _notify();
    await refreshBookedSlots();
  }

  void selectDuration(int durationMinutes) {
    if (!BookingSlotUtils.availableDurations.contains(durationMinutes) ||
        _selectedDurationMinutes == durationMinutes) {
      return;
    }
    _selectedDurationMinutes = durationMinutes;
    _slotNotice = null;
    _errorMessage = null;
    _isConflictError = false;

    final currentSlot = _selectedTimeSlot;
    if (currentSlot != null && isSlotConflicting(currentSlot)) {
      _selectedTimeSlot = null;
      _slotNotice =
          'Your previous start time overlaps an existing booking at $durationMinutes min. Please choose another time.';
    }
    _notify();
  }

  void selectTimeSlot(DateTime slot, {DateTime? nowOverride}) {
    if (!isSlotSelectable(slot, nowOverride: nowOverride)) {
      return;
    }
    _selectedTimeSlot = slot;
    _errorMessage = null;
    _isConflictError = false;
    _slotNotice = null;
    _notify();
  }

  void updatePurpose(String value) {
    _purpose = value;
    if (_errorMessage != null && !_isConflictError) {
      _errorMessage = null;
    }
    _notify();
  }

  void clearError() {
    _errorMessage = null;
    _isConflictError = false;
    _notify();
  }

  bool isSlotInPast(DateTime slot, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    return !slot.isAfter(now);
  }

  bool isSlotConflicting(DateTime slot) {
    final mentor = _selectedMentor;
    if (mentor == null) {
      return false;
    }
    return BookingSlotUtils.isSlotBlocked(
      mentorId: mentor.id,
      scheduledAt: slot,
      durationMinutes: _selectedDurationMinutes,
      bookedSlotIds: _bookedSlotIds,
    );
  }

  bool isSlotSelectable(DateTime slot, {DateTime? nowOverride}) {
    if (_selectedMentor == null) {
      return false;
    }
    if (isSlotInPast(slot, nowOverride: nowOverride)) {
      return false;
    }
    return !isSlotConflicting(slot);
  }

  /// Fetches occupied reservation slots for the currently selected mentor and
  /// date. Stale responses from earlier selections are discarded cleanly.
  Future<void> refreshBookedSlots() async {
    final mentor = _selectedMentor;
    if (mentor == null) {
      _bookedSlotIds = <String>{};
      _isLoadingSlots = false;
      _slotsErrorMessage = null;
      _notify();
      return;
    }

    final token = ++_slotsRequestToken;
    _isLoadingSlots = true;
    _slotsErrorMessage = null;
    _notify();

    final result = await _sessionRepository.getBookedSlotIds(
      mentorId: mentor.id,
      date: _selectedDate,
    );

    if (token != _slotsRequestToken || _disposed) {
      return;
    }

    result.fold(
      onSuccess: (slotIds) {
        _bookedSlotIds = slotIds;
        _slotsErrorMessage = null;
        if (_selectedTimeSlot != null && isSlotConflicting(_selectedTimeSlot!)) {
          _selectedTimeSlot = null;
          _slotNotice =
              'That time slot was just booked. Please pick another available time.';
        }
      },
      onFailure: (failure) {
        _slotsErrorMessage = failure.message;
      },
    );

    _isLoadingSlots = false;
    _notify();
  }

  /// Validates and atomically submits the meeting request.
  ///
  /// Returns the created [MentorshipSession] on success, or `null` when
  /// validation fails or a booking conflict occurs.
  Future<MentorshipSession?> submitBooking({
    required String menteeId,
    DateTime? nowOverride,
  }) async {
    final mentor = _selectedMentor;
    if (mentor == null) {
      _errorMessage = 'Please select a mentor.';
      _isConflictError = false;
      _notify();
      return null;
    }

    final slot = _selectedTimeSlot;
    if (slot == null) {
      _errorMessage = 'Please select an available time slot.';
      _isConflictError = false;
      _notify();
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _isConflictError = false;
    _slotNotice = null;
    _notify();

    final result = await _bookMeetingUseCase(
      BookingRequest(
        mentorId: mentor.id,
        mentorName: mentor.name,
        menteeId: menteeId,
        scheduledAt: slot,
        durationMinutes: _selectedDurationMinutes,
        purpose: _purpose,
      ),
      nowOverride: nowOverride,
    );

    MentorshipSession? created;
    switch (result) {
      case Success<MentorshipSession>(:final data):
        _lastBookedSession = data;
        _selectedTimeSlot = null;
        _purpose = '';
        _errorMessage = null;
        _isConflictError = false;
        created = data;
        _isSubmitting = false;
        await refreshBookedSlots();
      case ErrorResult<MentorshipSession>(:final failure):
        _errorMessage = failure.message;
        _isConflictError = failure is ConflictFailure;
        _isSubmitting = false;
        if (failure is ConflictFailure) {
          _selectedTimeSlot = null;
          await refreshBookedSlots();
        }
    }

    _notify();
    return created;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
