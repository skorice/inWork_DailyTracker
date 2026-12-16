import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/planner_task.dart';
import '../models/task_repeat_type.dart';

class TaskService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _firestore.collection('tasks');

  Stream<List<PlannerTask>> watchTasks() {
    return _tasks.orderBy('dateTime').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return PlannerTask.fromMap(id: doc.id, data: doc.data());
      }).toList();
    });
  }

  Future<String> addTask(PlannerTask task) async {
    final document = await _tasks.add(task.toMap());
    return document.id;
  }

  Future<void> updateTask(PlannerTask task) async {
    if (task.id == null) {
      throw ArgumentError('У задачи отсутствует ID');
    }
    await _tasks.doc(task.id).update(task.toMap());
  }

  Future<void> deleteTask(String id) async {
    await _tasks.doc(id).delete();
  }

  Future<void> setCompleted(String id, bool completed) async {
    await _tasks.doc(id).update({'isCompleted': completed});
  }

  // Статус повторения записывается для конкретной даты, а не всей серии.
  Future<void> setOccurrenceCompleted(
    PlannerTask task,
    bool completed,
  ) async {
    final id = task.id;
    if (id == null) throw ArgumentError('У задачи отсутствует ID');

    if (task.repeatType == TaskRepeatType.none) {
      await setCompleted(id, completed);
      return;
    }

    final occurrence = Timestamp.fromDate(task.scheduledDateTime);
    await _tasks.doc(id).update({
      'isCompleted': false,
      'completedOccurrences': completed
          ? FieldValue.arrayUnion([occurrence])
          : FieldValue.arrayRemove([occurrence]),
    });
  }

  // Удаление только одного появления: оно добавляется в список исключений.
  Future<void> skipOccurrence(PlannerTask task) async {
    final id = task.id;
    if (id == null) throw ArgumentError('У задачи отсутствует ID');

    await _tasks.doc(id).update({
      'skippedOccurrences': FieldValue.arrayUnion([
        Timestamp.fromDate(task.scheduledDateTime),
      ]),
    });
  }

  // Обрезает серию с выбранной даты, сохраняя все предыдущие повторения.
  Future<void> deleteFromOccurrence(PlannerTask task) async {
    final id = task.id;
    if (id == null) throw ArgumentError('У задачи отсутствует ID');

    final occurrence = task.scheduledDateTime;
    if (!occurrence.isAfter(task.dateTime)) {
      await deleteTask(id);
      return;
    }

    final cutoff = occurrence.subtract(const Duration(microseconds: 1));
    final beforeCutoff = task.completedOccurrences
        .where((date) => date.isBefore(occurrence))
        .map((date) => Timestamp.fromDate(date))
        .toList();
    final skippedBeforeCutoff = task.skippedOccurrences
        .where((date) => date.isBefore(occurrence))
        .map((date) => Timestamp.fromDate(date))
        .toList();

    await _tasks.doc(id).update({
      'recurrenceEndDate': Timestamp.fromDate(cutoff),
      'completedOccurrences': beforeCutoff,
      'skippedOccurrences': skippedBeforeCutoff,
    });
  }

  // Изменить только выбранное появление: исключаем его из серии
  // и создаём вместо него отдельную обычную задачу.
  Future<void> replaceOccurrenceWithOneOff(
    PlannerTask original,
    PlannerTask edited,
  ) async {
    final id = original.id;
    if (id == null) throw ArgumentError('У задачи отсутствует ID');

    final batch = _firestore.batch();
    final seriesRef = _tasks.doc(id);
    final oneOffRef = _tasks.doc();

    final oneOff = PlannerTask(
      dateTime: edited.dateTime,
      title: edited.title,
      description: edited.description,
      owner: edited.owner,
      color: edited.color,
      isImportant: edited.isImportant,
      isCompleted: edited.isCompleted,
      notificationEnabled: edited.notificationEnabled,
      reminderAt: edited.reminderAt,
      repeatType: TaskRepeatType.none,
      repeatInterval: 1,
    );

    batch.update(seriesRef, {
      'skippedOccurrences': FieldValue.arrayUnion([
        Timestamp.fromDate(original.scheduledDateTime),
      ]),
    });
    batch.set(oneOffRef, oneOff.toMap());
    await batch.commit();
  }

  // Перенос выбранного появления и всех последующих:
  // старая серия обрезается, новая начинается с новой даты.
  // Статусы и исключения будущих повторений также сдвигаются,
  // чтобы они сохранились на соответствующих новых датах.
  Future<void> splitSeriesFromOccurrence(
    PlannerTask original,
    PlannerTask edited,
  ) async {
    final id = original.id;
    if (id == null) throw ArgumentError('У задачи отсутствует ID');

    final occurrence = original.scheduledDateTime;
    final batch = _firestore.batch();
    final oldSeriesRef = _tasks.doc(id);
    final newSeriesRef = _tasks.doc();

    if (!occurrence.isAfter(original.dateTime)) {
      batch.delete(oldSeriesRef);
    } else {
      final cutoff = occurrence.subtract(const Duration(microseconds: 1));
      final completedBefore = original.completedOccurrences
          .where((date) => date.isBefore(occurrence))
          .map((date) => Timestamp.fromDate(date))
          .toList();
      final skippedBefore = original.skippedOccurrences
          .where((date) => date.isBefore(occurrence))
          .map((date) => Timestamp.fromDate(date))
          .toList();

      batch.update(oldSeriesRef, {
        'recurrenceEndDate': Timestamp.fromDate(cutoff),
        'completedOccurrences': completedBefore,
        'skippedOccurrences': skippedBefore,
        'isCompleted': false,
      });
    }

    DateTime shiftFutureDate(DateTime date) {
      return PlannerTask.shiftByCalendarDelta(
        base: date,
        from: occurrence,
        to: edited.dateTime,
      );
    }

    final completedFuture = original.completedOccurrences
        .where((date) => !date.isBefore(occurrence))
        .map(shiftFutureDate)
        .toList();

    if (edited.isCompleted &&
        !completedFuture.any(
          (date) => date.isAtSameMomentAs(edited.dateTime),
        )) {
      completedFuture.add(edited.dateTime);
    }

    final skippedFuture = original.skippedOccurrences
        .where((date) => !date.isBefore(occurrence))
        .map(shiftFutureDate)
        .toList();

    final shiftedEndDate = original.recurrenceEndDate == null
        ? null
        : shiftFutureDate(original.recurrenceEndDate!);

    final newSeries = PlannerTask(
      dateTime: edited.dateTime,
      title: edited.title,
      description: edited.description,
      owner: edited.owner,
      color: edited.color,
      isImportant: edited.isImportant,
      isCompleted: edited.repeatType == TaskRepeatType.none
          ? edited.isCompleted
          : false,
      notificationEnabled: edited.notificationEnabled,
      reminderAt: edited.reminderAt,
      repeatType: edited.repeatType,
      repeatInterval: edited.repeatInterval,
      completedOccurrences: edited.repeatType == TaskRepeatType.none
          ? const []
          : completedFuture,
      skippedOccurrences: edited.repeatType == TaskRepeatType.none
          ? const []
          : skippedFuture,
      recurrenceEndDate: edited.repeatType == TaskRepeatType.none
          ? null
          : shiftedEndDate,
    );

    batch.set(newSeriesRef, newSeries.toMap());
    await batch.commit();
  }
}
