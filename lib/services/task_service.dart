import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/planner_task.dart';

class TaskService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Общая коллекция задач для обоих пользователей.
  CollectionReference<Map<String, dynamic>> get _tasks =>
      _firestore.collection('tasks');

  // Получение всех задач в реальном времени.
  Stream<List<PlannerTask>> watchTasks() {
    return _tasks.orderBy('dateTime').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return PlannerTask.fromMap(
          id: doc.id,
          data: doc.data(),
        );
      }).toList();
    });
  }

  // Создание задачи.
  Future<String> addTask(PlannerTask task) async {
    final document = await _tasks.add(task.toMap());
    return document.id;
  }

  // Обновление задачи.
  Future<void> updateTask(PlannerTask task) async {
    if (task.id == null) {
      throw ArgumentError('У задачи отсутствует ID');
    }

    await _tasks.doc(task.id).update(task.toMap());
  }

  // Удаление задачи.
  Future<void> deleteTask(String id) async {
    await _tasks.doc(id).delete();
  }

  // Изменение статуса выполнения.
  Future<void> setCompleted(String id, bool completed) async {
    await _tasks.doc(id).update({
      'isCompleted': completed,
    });
  }
}