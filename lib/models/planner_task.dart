import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'task_repeat_type.dart';

class PlannerTask {
  const PlannerTask({
    this.id,
    required this.dateTime,
    required this.title,
    this.description = '',
    required this.owner,
    required this.color,
    this.isImportant = false,
    this.isCompleted = false,
    this.notificationEnabled = false,
    this.reminderAt,
    this.repeatType = TaskRepeatType.none,
    this.repeatInterval = 1,
    this.completedOccurrences = const [],
    this.skippedOccurrences = const [],
    this.recurrenceEndDate,
    this.occurrenceDateTime,
  });

  // ID документа Firestore. У виртуального повторения ID общий с серией.
  final String? id;

  // Исходная дата серии.
  final DateTime dateTime;

  final String title;
  final String description;
  final String owner;
  final Color color;
  final bool isImportant;
  final bool isCompleted;

  final bool notificationEnabled;
  final DateTime? reminderAt;

  final TaskRepeatType repeatType;
  final int repeatInterval;

  // Статусы и исключения хранятся по конкретным датам появления.
  final List<DateTime> completedOccurrences;
  final List<DateTime> skippedOccurrences;

  // Последняя дата/время серии. null означает без ограничения.
  final DateTime? recurrenceEndDate;

  // Виртуальная дата конкретного экземпляра, не сохраняется в Firestore.
  final DateTime? occurrenceDateTime;

  DateTime get scheduledDateTime => occurrenceDateTime ?? dateTime;

  DateTime? get scheduledReminderAt {
    if (reminderAt == null || occurrenceDateTime == null) {
      return reminderAt;
    }

    if (repeatType == TaskRepeatType.everyNHours) {
      return reminderAt!.add(occurrenceDateTime!.difference(dateTime));
    }

    return shiftByCalendarDelta(
      base: reminderAt!,
      from: dateTime,
      to: occurrenceDateTime!,
    );
  }

  PlannerTask forOccurrence(DateTime occurrence) {
    final isOccurrenceCompleted = completedOccurrences.any(
      (date) => date.isAtSameMomentAs(occurrence),
    );


    return PlannerTask(
      id: id,
      dateTime: dateTime,
      occurrenceDateTime: occurrence,
      title: title,
      description: description,
      owner: owner,
      color: color,
      isImportant: isImportant,
      // У повторяющихся задач больше не используем старый общий флаг.
      // Ранее он мог ошибочно отметить исходный экземпляр всей серии.
      isCompleted: isOccurrenceCompleted,
      notificationEnabled: notificationEnabled,
      reminderAt: reminderAt,
      repeatType: repeatType,
      repeatInterval: repeatInterval,
      completedOccurrences: completedOccurrences,
      skippedOccurrences: skippedOccurrences,
      recurrenceEndDate: recurrenceEndDate,
    );
  }

  // Переносит базовое напоминание на новую дату/время задачи,
  // сохраняя исходную разницу между временем задачи и напоминания.
  static DateTime shiftByCalendarDelta({
    required DateTime base,
    required DateTime from,
    required DateTime to,
  }) {
    final fromDay = DateTime.utc(from.year, from.month, from.day);
    final toDay = DateTime.utc(to.year, to.month, to.day);
    final dayDifference = toDay.difference(fromDay).inDays;

    return DateTime(
      base.year,
      base.month,
      base.day + dayDifference,
      base.hour + to.hour - from.hour,
      base.minute + to.minute - from.minute,
      base.second + to.second - from.second,
      base.millisecond + to.millisecond - from.millisecond,
      base.microsecond + to.microsecond - from.microsecond,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dateTime': Timestamp.fromDate(dateTime),
      'title': title,
      'description': description,
      'owner': owner,
      'color': color.toARGB32(),
      'isImportant': isImportant,
      'isCompleted': isCompleted,
      'notificationEnabled': notificationEnabled,
      'reminderAt': reminderAt == null
          ? null
          : Timestamp.fromDate(reminderAt!),
      'repeatType': repeatType.name,
      'repeatInterval': repeatInterval,
      'completedOccurrences': completedOccurrences
          .map(Timestamp.fromDate)
          .toList(),
      'skippedOccurrences': skippedOccurrences
          .map(Timestamp.fromDate)
          .toList(),
      'recurrenceEndDate': recurrenceEndDate == null
          ? null
          : Timestamp.fromDate(recurrenceEndDate!),
    };
  }

  factory PlannerTask.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return PlannerTask(
      id: id,
      dateTime: _readDateTime(data['dateTime']),
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      owner: data['owner'] as String? ?? 'Оба',
      color: Color(
        (data['color'] as num?)?.toInt() ?? 0xFFB8ACFF,
      ),
      isImportant: data['isImportant'] as bool? ?? false,
      isCompleted: data['isCompleted'] as bool? ?? false,
      notificationEnabled: data['notificationEnabled'] as bool? ?? false,
      reminderAt: _readNullableDateTime(data['reminderAt']),
      repeatType: TaskRepeatType.values.firstWhere(
        (type) => type.name == data['repeatType'],
        orElse: () => TaskRepeatType.none,
      ),
      repeatInterval: (data['repeatInterval'] as num?)?.toInt() ?? 1,
      completedOccurrences: _readDateTimeList(data['completedOccurrences']),
      skippedOccurrences: _readDateTimeList(data['skippedOccurrences']),
      recurrenceEndDate: _readNullableDateTime(data['recurrenceEndDate']),
    );
  }

  static DateTime _readDateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;

    throw const FormatException('Некорректная дата задачи в Firestore');
  }

  static DateTime? _readNullableDateTime(Object? value) {
    if (value == null) return null;
    return _readDateTime(value);
  }

  static List<DateTime> _readDateTimeList(Object? value) {
    if (value is! Iterable) return const [];

    final result = <DateTime>[];
    for (final item in value) {
      if (item is Timestamp) {
        result.add(item.toDate());
      } else if (item is DateTime) {
        result.add(item);
      }
    }
    return result;
  }
}
