import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
import 'package:mentorio/features/sessions/presentation/controllers/booking_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Accessible, responsive screen for requesting a mentor meeting by choosing
/// a mentor, date, duration, non-conflicting time slot, and meeting purpose.
class BookMeetingScreen extends StatefulWidget {
  const BookMeetingScreen({
    required this.bookingController,
    required this.mentorsController,
    required this.menteeId,
    required this.onBack,
    required this.onBooked,
    this.initialMentorId,
    super.key,
  });

  final BookingController bookingController;
  final MentorsController mentorsController;
  final String menteeId;
  final String? initialMentorId;
  final VoidCallback onBack;
  final ValueChanged<String> onBooked;

  @override
  State<BookMeetingScreen> createState() => _BookMeetingScreenState();
}

class _BookMeetingScreenState extends State<BookMeetingScreen> {
  final TextEditingController _purposeController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _purposeController.addListener(_syncPurpose);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeForm();
    });
  }

  @override
  void didUpdateWidget(covariant BookMeetingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMentorId != widget.initialMentorId &&
        widget.initialMentorId != null) {
      final mentor = widget.mentorsController.findById(widget.initialMentorId!);
      if (mentor != null) {
        widget.bookingController.selectMentor(mentor);
      }
    }
  }

  @override
  void dispose() {
    _purposeController
      ..removeListener(_syncPurpose)
      ..dispose();
    super.dispose();
  }

  void _syncPurpose() {
    widget.bookingController.updatePurpose(_purposeController.text);
  }

  Future<void> _initializeForm() async {
    if (_initialized || !mounted) {
      return;
    }
    _initialized = true;

    if (widget.mentorsController.mentors == null &&
        !widget.mentorsController.isLoading) {
      await widget.mentorsController.loadMentors();
    }

    if (!mounted) {
      return;
    }

    final mentors = widget.mentorsController.mentors ?? const <Mentor>[];
    final initialMentor = widget.initialMentorId != null
        ? widget.mentorsController.findById(widget.initialMentorId!)
        : null;

    await widget.bookingController.prepareBooking(
      initialMentor: initialMentor,
      mentors: mentors,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = BookingSlotUtils.dateOnly(now);
    final selected = widget.bookingController.selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: selected.isBefore(today) ? today : selected,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      helpText: 'Select meeting date',
    );
    if (picked != null && mounted) {
      await widget.bookingController.selectDate(picked);
    }
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    final session = await widget.bookingController.submitBooking(
      menteeId: widget.menteeId,
    );
    if (!mounted || session == null) {
      return;
    }

    _purposeController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Meeting request sent to ${session.mentorName} for ${DateFormatter.dateAndTime(session.scheduledAt)}.',
        ),
      ),
    );
    widget.onBooked(session.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request a Meeting'),
        leading: IconButton(
          tooltip: 'Back to sessions',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
      ),
      body: ResponsiveContentContainer(
        maxWidth: 780,
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[
            widget.mentorsController,
            widget.bookingController,
          ]),
          builder: (context, _) {
            final mentors = widget.mentorsController.mentors;
            if (widget.mentorsController.isLoading && mentors == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (mentors == null || mentors.isEmpty) {
              return EmptyStateView(
                icon: Icons.person_off_outlined,
                title: 'No mentors available',
                message: 'Please check back soon to book a mentorship session.',
                actionLabel: 'Back',
                onAction: widget.onBack,
              );
            }

            final booking = widget.bookingController;
            final selectedMentor = booking.selectedMentor;

            return Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // --- Step 1: Mentor ---
                    const AppSectionHeader(
                      title: '1. Choose a Mentor',
                      subtitle:
                          'Select who you would like to meet with and review their weekly schedule.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          DropdownButtonFormField<String>(
                            key: ValueKey<String?>(selectedMentor?.id),
                            initialValue: selectedMentor?.id,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Mentor',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                            items: mentors
                                .map(
                                  (mentor) => DropdownMenuItem<String>(
                                    value: mentor.id,
                                    child: Text(
                                      mentor.isAvailable
                                          ? '${mentor.name} — ${mentor.role}'
                                          : '${mentor.name} — ${mentor.role} (Waitlist)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            validator: (value) => value == null || value.isEmpty
                                ? 'Please select a mentor.'
                                : null,
                            onChanged: (mentorId) {
                              if (mentorId == null) {
                                return;
                              }
                              final mentor =
                                  widget.mentorsController.findById(mentorId);
                              if (mentor != null) {
                                booking.selectMentor(mentor);
                              }
                            },
                          ),
                          if (selectedMentor != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.md),
                            _SelectedMentorSummary(mentor: selectedMentor),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Step 2: Date ---
                    const AppSectionHeader(
                      title: '2. Select Date',
                      subtitle: 'Pick a preferred day up to 90 days ahead.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _QuickDateStrip(
                            selectedDate: booking.selectedDate,
                            onSelectDate: booking.selectDate,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.calendar_today_rounded,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Selected date',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    Text(
                                      DateFormatter.shortDate(
                                        booking.selectedDate,
                                      ),
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                              AppButton(
                                label: 'Change Date',
                                icon: Icons.edit_calendar_rounded,
                                variant: AppButtonVariant.outlined,
                                onPressed: _pickDate,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Step 3: Duration & Time ---
                    AppSectionHeader(
                      title: '3. Select Time & Duration',
                      subtitle:
                          'Already booked slots are disabled automatically to prevent conflicts.',
                      actionLabel: booking.isLoadingSlots ? null : 'Refresh',
                      onActionPressed: booking.isLoadingSlots
                          ? null
                          : booking.refreshBookedSlots,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Duration', style: theme.textTheme.titleSmall),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: BookingSlotUtils.availableDurations
                                .map(
                                  (duration) => ChoiceChip(
                                    label: Text('$duration min'),
                                    selected:
                                        booking.selectedDurationMinutes ==
                                            duration,
                                    onSelected: (_) =>
                                        booking.selectDuration(duration),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: <Widget>[
                              Text(
                                'Available Start Times',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              if (booking.isLoadingSlots)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          const _SlotLegend(),
                          const SizedBox(height: AppSpacing.md),
                          if (booking.slotsErrorMessage != null)
                            _InlineBanner(
                              icon: Icons.cloud_off_rounded,
                              message: booking.slotsErrorMessage!,
                              isError: true,
                            ),
                          if (booking.slotNotice != null) ...<Widget>[
                            _InlineBanner(
                              icon: Icons.info_outline_rounded,
                              message: booking.slotNotice!,
                              isError: false,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          _TimeSlotGrid(booking: booking),
                          if (booking.selectedTimeSlot != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.md),
                            const Divider(),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Selected: ${DateFormatter.shortDate(booking.selectedTimeSlot!)} • '
                                    '${DateFormatter.time12Hour(booking.selectedTimeSlot!)} – '
                                    '${DateFormatter.time12Hour(booking.selectedTimeSlot!.add(Duration(minutes: booking.selectedDurationMinutes)))} '
                                    '(${booking.selectedDurationMinutes} min)',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Step 4: Meeting Purpose ---
                    const AppSectionHeader(
                      title: '4. Meeting Purpose',
                      subtitle:
                          'Share what you would like to discuss so your mentor can prepare.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: TextFormField(
                        controller: _purposeController,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: BookingSlotUtils.maxPurposeLength,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Meeting purpose',
                          hintText:
                              'e.g., Review my Flutter architecture and plan next career steps.',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter the purpose of this meeting.';
                          }
                          if (trimmed.length <
                              BookingSlotUtils.minPurposeLength) {
                            return 'Please write at least ${BookingSlotUtils.minPurposeLength} characters.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // --- Error / Conflict Banner ---
                    if (booking.errorMessage != null) ...<Widget>[
                      _InlineBanner(
                        icon: booking.isConflictError
                            ? Icons.event_busy_rounded
                            : Icons.error_outline_rounded,
                        message: booking.errorMessage!,
                        isError: true,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // --- Actions ---
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: <Widget>[
                        SizedBox(
                          width: isMobile ? double.infinity : null,
                          child: AppButton(
                            label: 'Request Meeting',
                            icon: Icons.send_rounded,
                            variant: AppButtonVariant.primary,
                            isLarge: true,
                            isLoading: booking.isSubmitting,
                            onPressed: booking.isSubmitting ? null : _submit,
                          ),
                        ),
                        SizedBox(
                          width: isMobile ? double.infinity : null,
                          child: AppButton(
                            label: 'Cancel',
                            variant: AppButtonVariant.outlined,
                            isLarge: true,
                            onPressed:
                                booking.isSubmitting ? null : widget.onBack,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SelectedMentorSummary extends StatelessWidget {
  const _SelectedMentorSummary({required this.mentor});

  final Mentor mentor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(110),
        borderRadius: AppRadius.mdBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                AppAvatar(
                  name: mentor.name,
                  photoUrl: mentor.photoUrl,
                  radius: 24,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(mentor.name, style: theme.textTheme.titleMedium),
                      Text(
                        '${mentor.role} • ${mentor.company}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                AppStatusBadge(
                  label: mentor.isAvailable ? 'Available' : 'Waitlist',
                  tone: mentor.isAvailable
                      ? AppStatusTone.success
                      : AppStatusTone.warning,
                ),
              ],
            ),
            if (mentor.availabilitySlots.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      mentor.availabilitySlots.first,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
            if (!mentor.isAvailable) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Note: This mentor is currently on waitlist; you can still submit a request for an open slot.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.brightness == Brightness.dark
                      ? AppColors.warningDark
                      : AppColors.warning,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickDateStrip extends StatelessWidget {
  const _QuickDateStrip({
    required this.selectedDate,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;

  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final today = BookingSlotUtils.dateOnly(DateTime.now());
    final dates = List<DateTime>.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day + index),
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (var i = 0; i < dates.length; i++) ...<Widget>[
            ChoiceChip(
              label: Text(
                i == 0
                    ? 'Today (${dates[i].day})'
                    : i == 1
                        ? 'Tomorrow (${dates[i].day})'
                        : '${_weekdays[dates[i].weekday - 1]} ${dates[i].day}',
              ),
              selected: selectedDate == dates[i],
              onSelected: (_) => onSelectDate(dates[i]),
            ),
            if (i < dates.length - 1) const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _SlotLegend extends StatelessWidget {
  const _SlotLegend();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        _LegendItem(
          icon: Icons.radio_button_unchecked_rounded,
          color: theme.colorScheme.primary,
          label: 'Available',
        ),
        _LegendItem(
          icon: Icons.check_circle_rounded,
          color: theme.colorScheme.primary,
          label: 'Selected',
        ),
        _LegendItem(
          icon: Icons.block_rounded,
          color: theme.colorScheme.onSurfaceVariant,
          label: 'Booked / Conflict',
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _TimeSlotGrid extends StatelessWidget {
  const _TimeSlotGrid({required this.booking});

  final BookingController booking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slots = booking.candidateTimeSlots;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: slots.map((slot) {
        final isBooked = booking.isSlotConflicting(slot);
        final isPast = booking.isSlotInPast(slot);
        final isDisabled = isBooked || isPast || booking.isLoadingSlots;
        final isSelected = booking.selectedTimeSlot == slot;
        final label = DateFormatter.time12Hour(slot);
        final tooltip = isBooked
            ? '$label is already booked or overlaps another meeting'
            : isPast
                ? '$label has already passed'
                : 'Select $label';

        return Tooltip(
          message: tooltip,
          child: Semantics(
            button: true,
            enabled: !isDisabled,
            selected: isSelected,
            label: tooltip,
            child: ChoiceChip(
              avatar: isSelected
                  ? Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: theme.colorScheme.onPrimary,
                    )
                  : isBooked
                      ? const Icon(Icons.block_rounded, size: 16)
                      : null,
              label: Text(
                isBooked ? '$label (Booked)' : label,
                style: isBooked
                    ? const TextStyle(decoration: TextDecoration.lineThrough)
                    : null,
              ),
              selected: isSelected,
              selectedColor: theme.colorScheme.primary,
              labelStyle: isSelected
                  ? TextStyle(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.w600,
                    )
                  : null,
              onSelected: isDisabled ? null : (_) => booking.selectTimeSlot(slot),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _InlineBanner extends StatelessWidget {
  const _InlineBanner({
    required this.icon,
    required this.message,
    required this.isError,
  });

  final IconData icon;
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isError
        ? (isDark ? AppColors.errorDark : AppColors.error)
        : (isDark ? AppColors.warningDark : AppColors.warning);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withAlpha(isDark ? 42 : 24),
        borderRadius: AppRadius.mdBorder,
        border: Border.all(color: accent.withAlpha(isDark ? 140 : 96)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: accent),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
