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
  });

  // ID документа в Firestore.
  final String? id;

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

  // Преобразование задачи в формат Firestore.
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
    };
  }

  // Создание задачи из документа Firestore.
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
      notificationEnabled:
          data['notificationEnabled'] as bool? ?? false,
      reminderAt: _readNullableDateTime(data['reminderAt']),
      repeatType: TaskRepeatType.values.firstWhere(
        (type) => type.name == data['repeatType'],
        orElse: () => TaskRepeatType.none,
      ),
      repeatInterval:
          (data['repeatInterval'] as num?)?.toInt() ?? 1,
    );
  }

  // Чтение даты из Firestore.
  static DateTime _readDateTime(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    throw const FormatException(
      'Некорректная дата задачи в Firestore',
    );
  }

  // Чтение необязательной даты напоминания.
  static DateTime? _readNullableDateTime(Object? value) {
    if (value == null) return null;

    return _readDateTime(value);
  }
}