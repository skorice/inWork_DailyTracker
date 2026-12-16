import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/planner_task.dart';
import 'task_recurrence.dart';

class NotificationPermissionResult {
  const NotificationPermissionResult({
    required this.notificationsGranted,
    required this.exactTimingGranted,
    required this.isAndroid,
  });

  final bool notificationsGranted;
  final bool exactTimingGranted;
  final bool isAndroid;
}

class _ReminderToSchedule {
  const _ReminderToSchedule({
    required this.id,
    required this.task,
    required this.reminderAt,
  });

  final int id;
  final PlannerTask task;
  final DateTime reminderAt;
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _scheduleHorizonDays = 30;

  // На некоторых устройствах Android ограничено примерно 500 будильников.
  // Оставляем запас, чтобы не занять весь системный лимит.
  static const int _maxScheduledNotifications = 450;

  static const String _scheduledIdsKey = 'dailytracker_scheduled_reminders_v1';
  static const String _lastUserIdKey = 'dailytracker_notification_user_id';
  // Связь Firebase UID с владельцем задач.
  // При необходимости роли можно поменять местами, не меняя логику уведомлений.
  static const Map<String, String> _firebaseUidToOwner = {
    'R7NzhkzvupSyfBnszrZkATnIMy12': 'Юкич',
    'zSMJRCX9sWTCKVzJzLZoaS71PH02': 'Кора',
  };
  static const String _channelId = 'dailytracker_task_reminders';

  static const String _windowsAppUserModelId = 'com.example.dailytracker';
  static const String _windowsGuid = '8543db53-5920-4655-bc16-6ac95f11ba6c';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  bool _initialized = false;
  Future<void> _syncQueue = Future<void>.value();

  bool get isSupported {
    if (kIsWeb) return false;

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  Future<void> initialize() async {
  if (_initialized || !isSupported) return;

  tzdata.initializeTimeZones();

  final localTimeZone = await FlutterTimezone.getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(localTimeZone.identifier));

  final isAndroid = defaultTargetPlatform == TargetPlatform.android;
  final isWindows = defaultTargetPlatform == TargetPlatform.windows;

  final settings = InitializationSettings(
    android: isAndroid
        ? const AndroidInitializationSettings('ic_stat_notification')
        : null,
    windows: isWindows
        ? WindowsInitializationSettings(
            appName: 'DailyTracker',
            appUserModelId: _windowsAppUserModelId,
            guid: _windowsGuid,
          )
        : null,
  );

  await _plugin.initialize(
    settings: settings,
    onDidReceiveNotificationResponse: (response) {
      debugPrint('Нажато уведомление DailyTracker: ${response.payload}');
    },
  );

  _initialized = true;

}
  String? _ownerForFirebaseUser(String userId) {
    return _firebaseUidToOwner[userId];
  }

  Future<NotificationPermissionResult> requestPermissions() async {
    await initialize();

    if (!isSupported) {
      return const NotificationPermissionResult(
        notificationsGranted: false,
        exactTimingGranted: false,
        isAndroid: false,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.windows) {
      // Windows не предоставляет отдельный запрос разрешений через этот плагин.
      // Разрешение показа уведомлений регулируется настройками Windows.
      return const NotificationPermissionResult(
        notificationsGranted: true,
        exactTimingGranted: true,
        isAndroid: false,
      );
    }

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) {
      return const NotificationPermissionResult(
        notificationsGranted: false,
        exactTimingGranted: false,
        isAndroid: true,
      );
    }

    // Запрашиваем только обычное разрешение на показ уведомлений.
    // Специальный доступ к точным будильникам приложению не требуется.
    final notificationsGranted =
        await android.requestNotificationsPermission() ?? false;

    return NotificationPermissionResult(
      notificationsGranted: notificationsGranted,
      exactTimingGranted: false,
      isAndroid: true,
    );
  }

  // Сериализуем пересчёт, чтобы параллельные обновления Firestore
  // не создавали дублирующиеся уведомления.
  Future<void> syncTasks(
    List<PlannerTask> tasks, {
    required String userId,
  }) {
    final taskSnapshot = List<PlannerTask>.unmodifiable(tasks);

    final nextSync = _syncQueue
        .catchError((Object error) {
          debugPrint('Предыдущая синхронизация уведомлений завершилась ошибкой: $error');
        })
        .then((_) => _syncTasks(taskSnapshot, userId: userId));

    _syncQueue = nextSync;
    return nextSync;
  }

  Future<void> _syncTasks(
    List<PlannerTask> tasks, {
    required String userId,
  }) async {
    await initialize();
    if (!isSupported) return;

    // При смене аккаунта убираем будущие напоминания предыдущего аккаунта.
    final previousUserId = await _preferences.getString(_lastUserIdKey);
    if (previousUserId != userId) {
      await _cancelStoredFutureNotifications();
      await _preferences.setString(_lastUserIdKey, userId);
    }

    // Пользователь определяется по уже выполненному входу в Firebase Auth.
    // Дополнительного выбора владельца на устройстве нет.
    final owner = _ownerForFirebaseUser(userId);
    debugPrint('[NOTIFY] UID=$userId');
debugPrint('[NOTIFY] Владелец=${owner ?? "НЕ НАЙДЕН"}');
    if (owner == null) {
      debugPrint(
        'Для Firebase UID $userId не задан владелец задач. ' 
        'Добавьте UID в _firebaseUidToOwner в notification_service.dart.',
      );
      await _cancelStoredFutureNotifications();
      return;
    }

    final relevantTasks = tasks.where((task) {
      return task.owner == 'Оба' || task.owner == owner;
    }).toList();

    final now = DateTime.now();
    debugPrint(
      '[NOTIFY] Локальное время: ${now.toIso8601String()}, '
      'часовой пояс: ${tz.local.name}',
    );
    debugPrint(
      '[NOTIFY] Всего задач=${tasks.length}, '
      'задач владельца=${relevantTasks.length}',
    );
    final horizonEnd = now.add(const Duration(days: _scheduleHorizonDays));
    final firstDay = DateTime(now.year, now.month, now.day);
    final lastDay = DateTime(
      horizonEnd.year,
      horizonEnd.month,
      horizonEnd.day,
    ).add(const Duration(days: 1));

    final reminders = <_ReminderToSchedule>[];
    final usedIds = <int>{};

    for (var day = firstDay; !day.isAfter(lastDay); day =
        day.add(const Duration(days: 1))) {
      final occurrences = TaskRecurrence.occurrencesForDay(
        relevantTasks,
        day,
      );

      for (final occurrence in occurrences) {
        if (!occurrence.notificationEnabled ||
            occurrence.reminderAt == null ||
            occurrence.isCompleted) {
          continue;
        }

        final reminderAt = occurrence.scheduledReminderAt;
        if (reminderAt == null ||
            !reminderAt.isAfter(now) ||
            reminderAt.isAfter(horizonEnd)) {
          continue;
        }

        final id = _makeNotificationId(
          occurrence.id ?? occurrence.title,
          occurrence.scheduledDateTime,
          usedIds,
        );

        reminders.add(
          _ReminderToSchedule(
            id: id,
            task: occurrence,
            reminderAt: reminderAt,
          ),
        );
      }
    }

    reminders.sort((a, b) => a.reminderAt.compareTo(b.reminderAt));
    final limitedReminders = reminders.take(_maxScheduledNotifications).toList();
    debugPrint('[NOTIFY] Найдено будущих напоминаний: ${limitedReminders.length}');

    final android = defaultTargetPlatform == TargetPlatform.android
        ? _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        : null;

    var notificationsAllowed = true;
    if (android != null) {
      notificationsAllowed = await android.areNotificationsEnabled() ?? false;
    }

    final newSchedules = <int, _ReminderToSchedule>{
      for (final reminder in limitedReminders) reminder.id: reminder,
    };

    await _cancelRemovedFutureNotifications(newSchedules);

    if (!notificationsAllowed) {
      debugPrint('[NOTIFY] ОСТАНОВКА: Android запретил показ уведомлений.');
      return;
    }

    final oldEntries = await _readStoredSchedules();
    final oldTimesById = <int, int>{
      for (final entry in oldEntries) entry.id: entry.scheduledAtMs,
    };
    final details = _notificationDetails();

    // Сверяем локальную запись с реальным списком Android pending-запросов.
    // SharedPreferences сами по себе не доказывают, что Android сохранил расписание.
    final pendingRequests = android != null
        ? await _plugin.pendingNotificationRequests()
        : <PendingNotificationRequest>[];
    final pendingIds = pendingRequests.map((request) => request.id).toSet();
    if (android != null) {
      debugPrint(
        '[NOTIFY] Android pending: ${pendingRequests.length}, '
        'разрешены уведомления: $notificationsAllowed',
      );
    }

    final successfullyScheduled = <_ReminderToSchedule>[];

    for (final reminder in limitedReminders) {
      final scheduledAtMs = reminder.reminderAt.millisecondsSinceEpoch;
      final oldTime = oldTimesById[reminder.id];
      final alreadyPending = pendingIds.contains(reminder.id);

      debugPrint(
        '[NOTIFY] Проверка: id=${reminder.id}, '
        'задача="${reminder.task.title}", '
        'время=${reminder.reminderAt.toIso8601String()}, '
        'сохраненоРанее=${oldTime == scheduledAtMs}, '
        'естьВAndroid=$alreadyPending',
      );

      // Пропускаем только если совпадает время и Android действительно
      // сообщает, что уведомление находится в очереди.
      if (oldTime == scheduledAtMs && (android == null || alreadyPending)) {
        successfullyScheduled.add(reminder);
        continue;
      }

      try {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: reminder.task.title,
          body: _notificationBody(reminder.task),
          scheduledDate: tz.TZDateTime.from(reminder.reminderAt, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '${reminder.task.id}|'
              '${reminder.task.scheduledDateTime.toIso8601String()}',
        );
        successfullyScheduled.add(reminder);
        debugPrint(
          '[NOTIFY] УСПЕШНО поставлено: id=${reminder.id}, '
          'время=${reminder.reminderAt.toIso8601String()}',
        );
      } catch (error, stackTrace) {
        debugPrint(
          '[NOTIFY] ОШИБКА постановки: id=${reminder.id}, '
          'задача="${reminder.task.title}", '
          'время=${reminder.reminderAt.toIso8601String()}, ошибка=$error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
    }

    // Сохраняем только те напоминания, которые уже были найдены в очереди
    // Android или для которых вызов zonedSchedule завершился без ошибки.
    await _storeSchedules(successfullyScheduled);

    if (android != null) {
      final pendingAfter = await _plugin.pendingNotificationRequests();
      debugPrint(
        '[NOTIFY] Итоговая проверка Android: ожидают=${pendingAfter.length}, '
        'успешно обработано=${successfullyScheduled.length}',
      );
    }
  }

  NotificationDetails _notificationDetails() {
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;

    return NotificationDetails(
      android: isAndroid
          ? const AndroidNotificationDetails(
              _channelId,
              'Напоминания о задачах',
              channelDescription: 'Напоминания из общего ежедневника',
              icon: 'ic_stat_notification',
              importance: Importance.max,
              priority: Priority.high,
              playSound: true,
              enableVibration: true,
            )
          : null,
      windows: !isAndroid ? WindowsNotificationDetails() : null,
    );
  }

  String _notificationBody(PlannerTask task) {
    final date = task.scheduledDateTime;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    final ownerText = task.owner == 'Оба' ? 'Общая задача' : task.owner;
    return '$ownerText. Запланировано на $day.$month.${date.year} в $hour:$minute.';
  }

  int _makeNotificationId(
    String taskId,
    DateTime occurrence,
    Set<int> usedIds,
  ) {
    final source = '$taskId:${occurrence.microsecondsSinceEpoch}';
    var hash = 0x811C9DC5;

    for (final codeUnit in source.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }

    if (hash == 0) hash = 1;
    while (usedIds.contains(hash)) {
      hash = hash == 0x7FFFFFFF ? 1 : hash + 1;
    }
    usedIds.add(hash);
    return hash;
  }

  Future<List<({int id, int scheduledAtMs})>> _readStoredSchedules() async {
    final values = await _preferences.getStringList(_scheduledIdsKey) ?? [];
    final result = <({int id, int scheduledAtMs})>[];

    for (final value in values) {
      final parts = value.split('|');
      if (parts.length != 2) continue;

      final id = int.tryParse(parts[0]);
      final scheduledAtMs = int.tryParse(parts[1]);
      if (id == null || scheduledAtMs == null) continue;

      result.add((id: id, scheduledAtMs: scheduledAtMs));
    }

    return result;
  }

  Future<void> _storeSchedules(
    List<_ReminderToSchedule> schedules,
  ) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final keepPastAfterMs = nowMs - const Duration(days: 7).inMilliseconds;
    final oldEntries = await _readStoredSchedules();
    final values = <String>{};

    // Не удаляем уже показанные уведомления из центра уведомлений Windows/Android.
    for (final entry in oldEntries) {
      if (entry.scheduledAtMs < nowMs &&
          entry.scheduledAtMs >= keepPastAfterMs) {
        values.add('${entry.id}|${entry.scheduledAtMs}');
      }
    }

    for (final reminder in schedules) {
      values.add(
        '${reminder.id}|${reminder.reminderAt.millisecondsSinceEpoch}',
      );
    }

    await _preferences.setStringList(_scheduledIdsKey, values.toList());
  }

  Future<void> _cancelRemovedFutureNotifications(
    Map<int, _ReminderToSchedule> newSchedules,
  ) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final oldEntries = await _readStoredSchedules();

    for (final entry in oldEntries) {
      final replacement = newSchedules[entry.id];
      final replacementTime = replacement?.reminderAt.millisecondsSinceEpoch;
      final timeChanged = replacement != null &&
          replacementTime != entry.scheduledAtMs;

      if (entry.scheduledAtMs > nowMs &&
          (replacement == null || timeChanged)) {
        await _plugin.cancel(id: entry.id);
      }
    }
  }

  Future<void> _cancelStoredFutureNotifications() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final oldEntries = await _readStoredSchedules();

    for (final entry in oldEntries) {
      if (entry.scheduledAtMs > nowMs) {
        await _plugin.cancel(id: entry.id);
      }
    }

    await _preferences.remove(_scheduledIdsKey);
  }
}
