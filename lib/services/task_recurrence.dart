import '../models/planner_task.dart';
import '../models/task_repeat_type.dart';

class TaskRecurrence {
  static List<PlannerTask> occurrencesForDay(
    List<PlannerTask> tasks,
    DateTime date,
  ) {
    final result = <PlannerTask>[];
    final dayStart = DateTime(date.year, date.month, date.day);

    for (final task in tasks) {
      if (task.repeatType == TaskRepeatType.none) {
        if (_isSameDay(task.dateTime, dayStart)) {
          result.add(task);
        }
        continue;
      }

      for (final occurrence in _occurrencesOnDay(task, dayStart)) {
        result.add(task.forOccurrence(occurrence));
      }
    }

    result.sort(
      (a, b) => a.scheduledDateTime.compareTo(b.scheduledDateTime),
    );
    return result;
  }

  static List<DateTime> _occurrencesOnDay(
    PlannerTask task,
    DateTime day,
  ) {
    final start = task.dateTime;
    final startDay = DateTime(start.year, start.month, start.day);

    if (day.isBefore(startDay)) return [];

    if (task.repeatType == TaskRepeatType.everyNHours) {
      return _hourlyOccurrences(task, day);
    }

    final startUtc = DateTime.utc(start.year, start.month, start.day);
    final dayUtc = DateTime.utc(day.year, day.month, day.day);
    final daysDifference = dayUtc.difference(startUtc).inDays;

    bool shouldOccur;
    switch (task.repeatType) {
      case TaskRepeatType.none:
        shouldOccur = false;
        break;
      case TaskRepeatType.daily:
        shouldOccur = true;
        break;
      case TaskRepeatType.everyNDays:
        shouldOccur = task.repeatInterval > 0 &&
            daysDifference % task.repeatInterval == 0;
        break;
      case TaskRepeatType.weekly:
        shouldOccur = daysDifference % 7 == 0;
        break;
      case TaskRepeatType.everyNWeeks:
        final interval = task.repeatInterval * 7;
        shouldOccur = interval > 0 && daysDifference % interval == 0;
        break;
      case TaskRepeatType.monthly:
        final monthDifference =
            (day.year - start.year) * 12 + day.month - start.month;
        final lastDay = DateTime(day.year, day.month + 1, 0).day;
        final expectedDay = start.day <= lastDay ? start.day : lastDay;
        shouldOccur = monthDifference >= 0 && day.day == expectedDay;
        break;
      case TaskRepeatType.everyNHours:
        shouldOccur = false;
        break;
    }

    if (!shouldOccur) return [];

    final occurrence = DateTime(
      day.year,
      day.month,
      day.day,
      start.hour,
      start.minute,
      start.second,
      start.millisecond,
      start.microsecond,
    );

    return _isAllowedOccurrence(task, occurrence) ? [occurrence] : [];
  }

  static List<DateTime> _hourlyOccurrences(PlannerTask task, DateTime day) {
    if (task.repeatInterval <= 0) return [];

    final start = task.dateTime;
    final dayStart = DateTime(day.year, day.month, day.day);
    final nextDay = DateTime(day.year, day.month, day.day + 1);
    final interval = Duration(hours: task.repeatInterval);
    final intervalUs = interval.inMicroseconds;
    if (intervalUs <= 0 || !nextDay.isAfter(start)) return [];

    var steps = 0;
    if (start.isBefore(dayStart)) {
      final difference = dayStart.difference(start).inMicroseconds;
      steps = (difference + intervalUs - 1) ~/ intervalUs;
    }

    var occurrence = start.add(
      Duration(microseconds: intervalUs * steps),
    );

    final result = <DateTime>[];
    while (occurrence.isBefore(nextDay)) {
      if (!occurrence.isBefore(dayStart) &&
          _isAllowedOccurrence(task, occurrence)) {
        result.add(occurrence);
      }
      occurrence = occurrence.add(interval);
    }
    return result;
  }

  static bool _isAllowedOccurrence(PlannerTask task, DateTime occurrence) {
    final end = task.recurrenceEndDate;
    if (end != null && occurrence.isAfter(end)) return false;

    final isSkipped = task.skippedOccurrences.any(
      (date) => date.isAtSameMomentAs(occurrence),
    );
    return !isSkipped;
  }

  static bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  static DateTime shiftDateTime({
    required DateTime base,
    required DateTime from,
    required DateTime to,
    required TaskRepeatType repeatType,
  }) {
    if (repeatType == TaskRepeatType.everyNHours) {
      return base.add(to.difference(from));
    }

    return PlannerTask.shiftByCalendarDelta(
      base: base,
      from: from,
      to: to,
    );
  }
}
