import 'package:flutter/material.dart';
import 'task_repeat_type.dart';

class PlannerTask {
  const PlannerTask({
    required this.dateTime,
    required this.title,
    this.description = '',
    required this.owner,
    required this.color,
    this.isImportant = false,
    this.notificationEnabled = false,
    this.reminderAt,
    this.repeatType = TaskRepeatType.none,
    this.repeatInterval = 1,
  });

  final DateTime dateTime;
  final String title;
  final String description;
  final String owner;
  final Color color;
  final bool isImportant;

  final bool notificationEnabled;
  final DateTime? reminderAt;

  final TaskRepeatType repeatType;
  final int repeatInterval;
}