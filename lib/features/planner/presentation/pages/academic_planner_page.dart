import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/planner_event.dart';
import '../../data/planner_service.dart';

class AcademicPlannerPage extends StatefulWidget {
  const AcademicPlannerPage({super.key, this.service});

  final PlannerService? service;

  @override
  State<AcademicPlannerPage> createState() => _AcademicPlannerPageState();
}

class _AcademicPlannerPageState extends State<AcademicPlannerPage> {
  late final PlannerService _service = widget.service ?? PlannerService();

  final DateTime _initialDate = DateUtils.dateOnly(DateTime.now());

  String _view = 'Week';
  String _filter = 'All';
  late DateTime _selectedDate = _initialDate;
  List<PlannerEvent> _events = const <PlannerEvent>[];

  List<DateTime> get _weekDates {
    final weekStart = DateUtils.dateOnly(
      _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1)),
    );
    return List.generate(7, (index) => weekStart.add(Duration(days: index)));
  }

  List<PlannerEvent> get _visibleEvents {
    final events = _events.where((event) {
      final matchesDate = _view == 'Agenda'
          ? !DateUtils.dateOnly(event.start)
                .isBefore(DateUtils.dateOnly(_selectedDate))
          : DateUtils.isSameDay(event.start, _selectedDate);
      final matchesFilter =
          _filter == 'All' ||
          (_filter == 'Lectures' &&
              ['Lecture', 'Discussion', 'Lab'].contains(event.type)) ||
          (_filter == 'Exams' && event.type == 'Exam') ||
          (_filter == 'Assignments' && event.type == 'Assignment') ||
          (_filter == 'Personal' && event.type == 'Personal');
      return matchesDate && matchesFilter;
    }).toList()..sort((a, b) => a.start.compareTo(b.start));
    return events;
  }

  int get _weekNumber {
    final weekStart = DateUtils.dateOnly(
      _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1)),
    );
    final yearStart = DateTime(weekStart.year);
    return 1 + weekStart.difference(yearStart).inDays ~/ 7;
  }

  @override
  Widget build(BuildContext context) {
    final uid = _service.currentUserId;
    if (uid == null || uid.trim().isEmpty) {
      return Scaffold(
        key: const Key('academic_planner_page'),
        appBar: AppBar(title: const Text('Academic Planner')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Sign in to manage your academic planner.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return StreamBuilder<List<PlannerEvent>>(
      stream: _service.watchEvents(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Academic Planner')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load your planner: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        _events = snapshot.data ?? const <PlannerEvent>[];
        return _buildPlanner(context, uid);
      },
    );
  }

  Widget _buildPlanner(BuildContext context, String uid) {
    final dayEvents = _events
        .where((event) => DateUtils.isSameDay(event.start, _selectedDate))
        .toList();
    final classCount = dayEvents
        .where((event) => ['Lecture', 'Discussion', 'Lab'].contains(event.type))
        .length;
    final taskCount = dayEvents
        .where((event) => event.isTask && !event.isCompleted)
        .length;
    final deadlines = _events.where((event) => event.isTask).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final openDeadlineCount = deadlines
        .where((event) => !event.isCompleted)
        .length;
    final visibleEvents = _visibleEvents;
    final focusMessage = _focusMessage(dayEvents);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      appBar: AppBar(
        title: const Text('Academic Planner'),
        backgroundColor: const Color(0xFFFAF8FF),
        actions: [
          IconButton.filled(
            key: const Key('planner_add_event'),
            tooltip: 'Add planner item',
            onPressed: () => _showPlannerDialog(uid: uid),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.surface,
            ),
            icon: const Icon(Icons.add),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _view == 'Month'
                          ? _formatMonth(_selectedDate)
                          : _formatMonth(_selectedDate),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Your personal study schedule',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('planner_previous_week'),
                tooltip: _periodTooltip(-1),
                visualDensity: VisualDensity.compact,
                onPressed: () => _movePeriod(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _view == 'Month' ? 'Month' : 'Week $_weekNumber',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: const Key('planner_next_week'),
                tooltip: _periodTooltip(1),
                visualDensity: VisualDensity.compact,
                onPressed: () => _movePeriod(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _PlannerViewSelector(
            selectedView: _view,
            onSelect: (view) => setState(() => _view = view),
          ),
          const SizedBox(height: 18),
          if (_view == 'Month')
            _MonthGrid(
              selectedDate: _selectedDate,
              events: _events,
              onSelectDate: (date) => setState(() => _selectedDate = date),
            )
          else
            _WeekRibbon(
              dates: _weekDates,
              selectedDate: _selectedDate,
              events: _events,
              onSelectDate: (date) => setState(() => _selectedDate = date),
            ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.calendar_month_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatDate(_selectedDate),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$classCount classes scheduled • $taskCount tasks due',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Active',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in [
                  'All',
                  'Exams',
                  'Assignments',
                  'Lectures',
                  'Personal',
                ]) ...[
                  ChoiceChip(
                    key: Key('planner_filter_$filter'),
                    label: Text(filter),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                    backgroundColor: const Color(0xFFEEF0FF),
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: _filter == filter
                          ? AppColors.surface
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    showCheckmark: false,
                    side: BorderSide.none,
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  _view == 'Agenda'
                      ? 'Upcoming agenda'
                      : 'Timeline • ${_formatDate(_selectedDate)}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              Text(
                '${visibleEvents.length} ${visibleEvents.length == 1 ? 'item' : 'items'}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (visibleEvents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    size: 40,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nothing scheduled for this view.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  TextButton(
                    onPressed: () => _showPlannerDialog(uid: uid),
                    child: const Text('Add a planner item'),
                  ),
                ],
              ),
            )
          else
            for (var index = 0; index < visibleEvents.length; index++) ...[
              _TimelineEventCard(
                event: visibleEvents[index],
                isLast: index == visibleEvents.length - 1,
                onToggleComplete: visibleEvents[index].isTask
                    ? (value) =>
                          _toggleComplete(uid, visibleEvents[index], value)
                    : null,
                onEdit: () =>
                    _showPlannerDialog(uid: uid, event: visibleEvents[index]),
                onDelete: () => _deleteEvent(uid, visibleEvents[index]),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Upcoming Deadlines',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (openDeadlineCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$openDeadlineCount due',
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              TextButton(
                onPressed: () => setState(() => _view = 'Agenda'),
                child: const Text('View all'),
              ),
            ],
          ),
          for (final event in deadlines)
            _DeadlineCard(
              event: event,
              onToggleComplete: (value) => _toggleComplete(uid, event, value),
              onEdit: () => _showPlannerDialog(uid: uid, event: event),
              onDelete: () => _deleteEvent(uid, event),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF0FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: AppColors.surface,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        focusMessage.title,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        focusMessage.message,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _showPlannerDialog(uid: uid),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(0, 38),
                  ),
                  child: const Text('Block time'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _movePeriod(int offset) {
    setState(() {
      if (_view == 'Month') {
        final targetMonth = DateTime(
          _selectedDate.year,
          _selectedDate.month + offset,
          1,
        );
        final lastDay = DateTime(
          targetMonth.year,
          targetMonth.month + 1,
          0,
        ).day;
        _selectedDate = DateTime(
          targetMonth.year,
          targetMonth.month,
          _selectedDate.day.clamp(1, lastDay).toInt(),
        );
      } else {
        final days = _view == 'Day' ? 1 : 7;
        _selectedDate = _selectedDate.add(Duration(days: days * offset));
      }
    });
  }

  String _periodTooltip(int offset) {
    final direction = offset < 0 ? 'Previous' : 'Next';
    final period = switch (_view) {
      'Month' => 'month',
      'Day' => 'day',
      _ => 'week',
    };
    return '$direction $period';
  }

  ({String title, String message}) _focusMessage(List<PlannerEvent> dayEvents) {
    if (dayEvents.isEmpty) {
      return (
        title: 'Open study time',
        message:
            'Nothing scheduled for this day. Add a block when you are ready.',
      );
    }
    final startOfDay = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final endOfDay = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      23,
      59,
    );
    final sorted = [...dayEvents]..sort((a, b) => a.start.compareTo(b.start));
    final firstStart = sorted.first.start;
    if (firstStart.difference(startOfDay).inMinutes >= 60) {
      return (
        title: 'Open study window',
        message:
            'Free before ${_formatTime(firstStart)}. Good time for a focused session.',
      );
    }
    final lastEnd = sorted
        .where((event) => event.end != null)
        .map((event) => event.end!)
        .fold<DateTime?>(null, (latest, end) {
          if (latest == null) return end;
          return end.isAfter(latest) ? end : latest;
        });
    if (lastEnd != null && endOfDay.difference(lastEnd).inMinutes >= 60) {
      return (
        title: 'Open study window',
        message:
            'Free after ${_formatTime(lastEnd)}. Good time for a focused session.',
      );
    }
    return (
      title: 'Packed schedule',
      message:
          '${sorted.length} ${sorted.length == 1 ? 'item' : 'items'} planned for this day.',
    );
  }

  Future<void> _toggleComplete(
    String uid,
    PlannerEvent event,
    bool? completed,
  ) async {
    try {
      await _service.setCompleted(uid, event.id, completed ?? false);
    } on Object catch (error) {
      _showMessage('Could not update planner item. $error');
    }
  }

  Future<void> _showPlannerDialog({
    required String uid,
    PlannerEvent? event,
  }) async {
    final result = await showDialog<PlannerEvent>(
      context: context,
      builder: (context) => _AddPlannerEventDialog(
        initialDate: event?.start ?? _selectedDate,
        event: event,
      ),
    );
    if (!mounted || result == null) return;

    try {
      if (event == null) {
        await _service.createEvent(
          uid,
          title: result.title,
          type: result.type,
          location: result.location,
          start: result.start,
          end: result.end,
        );
      } else {
        await _service.updateEvent(
          uid,
          PlannerEvent(
            id: event.id,
            title: result.title,
            type: result.type,
            location: result.location,
            start: result.start,
            end: result.end,
            isCompleted: event.isCompleted,
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _selectedDate = DateUtils.dateOnly(result.start);
        _filter = 'All';
        if (event == null) _view = 'Day';
      });
    } on Object catch (error) {
      _showMessage('Could not save planner item. $error');
    }
  }

  Future<void> _deleteEvent(String uid, PlannerEvent event) async {
    try {
      await _service.deleteEvent(uid, event.id);
    } on Object catch (error) {
      _showMessage('Could not delete planner item. $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PlannerViewSelector extends StatelessWidget {
  const _PlannerViewSelector({
    required this.selectedView,
    required this.onSelect,
  });

  final String selectedView;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    const views = ['Month', 'Week', 'Day', 'Agenda'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final view in views)
            Expanded(
              child: InkWell(
                key: Key('planner_view_$view'),
                borderRadius: BorderRadius.circular(999),
                onTap: () => onSelect(view),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: selectedView == view
                        ? AppColors.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    view,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selectedView == view
                          ? AppColors.primary
                          : AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: selectedView == view
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WeekRibbon extends StatelessWidget {
  const _WeekRibbon({
    required this.dates,
    required this.selectedDate,
    required this.events,
    required this.onSelectDate,
  });

  final List<DateTime> dates;
  final DateTime selectedDate;
  final List<PlannerEvent> events;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final date in dates)
          _DateBubble(
            date: date,
            selected: DateUtils.isSameDay(date, selectedDate),
            hasEvent: events.any(
              (event) => DateUtils.isSameDay(event.start, date),
            ),
            onTap: () => onSelectDate(date),
          ),
      ],
    );
  }
}

class _DateBubble extends StatelessWidget {
  const _DateBubble({
    required this.date,
    required this.selected,
    required this.hasEvent,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool hasEvent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return InkWell(
      key: Key('planner_date_${date.day}'),
      borderRadius: BorderRadius.circular(17),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 66,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(17),
          border: selected ? null : Border.all(color: AppColors.outline),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              weekdays[date.weekday - 1],
              style: TextStyle(
                color: selected ? AppColors.surface : AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${date.day}',
              style: TextStyle(
                color: selected ? AppColors.surface : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Icon(
              Icons.circle,
              size: 5,
              color: hasEvent
                  ? (selected ? AppColors.surface : AppColors.primary)
                  : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.selectedDate,
    required this.events,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final List<PlannerEvent> events;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(selectedDate.year, selectedDate.month);
    final gridStart = firstOfMonth.subtract(
      Duration(days: firstOfMonth.weekday - 1),
    );
    final dates = List.generate(
      35,
      (index) => gridStart.add(Duration(days: index)),
    );
    const weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      children: [
        Row(
          children: [
            for (final label in weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: dates.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (context, index) {
            final date = dates[index];
            final isSelected = DateUtils.isSameDay(date, selectedDate);
            final inMonth = date.month == selectedDate.month;
            final hasEvent = events.any(
              (event) => DateUtils.isSameDay(event.start, date),
            );
            return InkWell(
              key: Key('planner_month_date_${date.day}_${date.month}'),
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelectDate(date),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.surface
                            : (inMonth
                                  ? AppColors.textPrimary
                                  : AppColors.outlineVariant),
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                    if (hasEvent)
                      Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.surface
                              : AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TimelineEventCard extends StatelessWidget {
  const _TimelineEventCard({
    required this.event,
    required this.isLast,
    required this.onToggleComplete,
    required this.onEdit,
    required this.onDelete,
  });

  final PlannerEvent event;
  final bool isLast;
  final ValueChanged<bool?>? onToggleComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = _eventColor(event.type);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 58,
              child: Padding(
                padding: const EdgeInsets.only(top: 5, right: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatTime(event.start),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 11,
                      ),
                    ),
                    if (event.end != null)
                      Text(
                        _formatTime(event.end!),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontSize: 10),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  const SizedBox(height: 4),
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.22),
                          blurRadius: 0,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        margin: const EdgeInsets.only(top: 3),
                        color: AppColors.outline,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF0EFF8)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x080F172A),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  decoration: event.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                          ),
                        ),
                        _EventTypeChip(type: event.type),
                        PopupMenuButton<String>(
                          key: Key('planner_event_menu_${event.id}'),
                          tooltip: 'Item options',
                          onSelected: (value) {
                            if (value == 'edit') onEdit();
                            if (value == 'delete') onDelete();
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: color,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.location,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    if (event.isTask) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Checkbox(
                            key: Key('planner_complete_${event.id}'),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            value: event.isCompleted,
                            onChanged: onToggleComplete,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            event.isCompleted ? 'Completed' : 'Mark complete',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeadlineCard extends StatelessWidget {
  const _DeadlineCard({
    required this.event,
    required this.onToggleComplete,
    required this.onEdit,
    required this.onDelete,
  });

  final PlannerEvent event;
  final ValueChanged<bool?> onToggleComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isExam = event.type == 'Exam';
    final color = isExam ? AppColors.danger : AppColors.primary;
    return Container(
      key: Key('planner_deadline_${event.id}'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0EFF8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              isExam ? Icons.event_busy_outlined : Icons.assignment_outlined,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    decoration: event.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.schedule, size: 13, color: color),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${_formatDate(event.start)} • ${_formatTime(event.start)}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: color),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  event.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Checkbox(
            key: Key('planner_deadline_complete_${event.id}'),
            visualDensity: VisualDensity.compact,
            value: event.isCompleted,
            onChanged: onToggleComplete,
          ),
          PopupMenuButton<String>(
            key: Key('planner_deadline_menu_${event.id}'),
            tooltip: 'Item options',
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventTypeChip extends StatelessWidget {
  const _EventTypeChip({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final color = _eventColor(type);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AddPlannerEventDialog extends StatefulWidget {
  const _AddPlannerEventDialog({required this.initialDate, this.event});

  final DateTime initialDate;
  final PlannerEvent? event;

  @override
  State<_AddPlannerEventDialog> createState() => _AddPlannerEventDialogState();
}

class _AddPlannerEventDialogState extends State<_AddPlannerEventDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _locationController;
  late DateTime _date;
  late TimeOfDay _time;
  late String _type;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event?.title ?? '');
    _locationController = TextEditingController(
      text: widget.event?.location == 'No location added'
          ? ''
          : (widget.event?.location ?? ''),
    );
    _date = widget.initialDate;
    _time = widget.event == null
        ? const TimeOfDay(hour: 15, minute: 45)
        : TimeOfDay.fromDateTime(widget.event!.start);
    _type = widget.event?.type ?? 'Assignment';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.event == null ? 'Add planner item' : 'Edit planner item',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('planner_event_title'),
                controller: _titleController,
                autofocus: false,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a title'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('planner_event_location'),
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location or notes',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('planner_event_type'),
                initialValue: _type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Type'),
                items:
                    const [
                          'Assignment',
                          'Exam',
                          'Lecture',
                          'Discussion',
                          'Lab',
                          'Personal',
                        ]
                        .map(
                          (type) =>
                              DropdownMenuItem(value: type, child: Text(type)),
                        )
                        .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      key: const Key('planner_event_date'),
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_formatDate(_date)),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      key: const Key('planner_event_time'),
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(_time.format(context)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('planner_event_save'),
          onPressed: _save,
          child: Text(widget.event == null ? 'Save' : 'Save changes'),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time != null) setState(() => _time = time);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    Navigator.of(context).pop(
      PlannerEvent(
        id: '',
        title: _titleController.text.trim(),
        type: _type,
        location: _locationController.text.trim().isEmpty
            ? 'No location added'
            : _locationController.text.trim(),
        start: start,
      ),
    );
  }
}

Color _eventColor(String type) {
  return switch (type) {
    'Exam' => AppColors.danger,
    'Assignment' => AppColors.primary,
    'Lab' => AppColors.cyan,
    'Discussion' => AppColors.secondary,
    _ => AppColors.primary,
  };
}

String _formatDate(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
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
  return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
}

String _formatMonth(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

String _formatTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
}
