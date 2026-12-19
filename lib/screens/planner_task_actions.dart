part of 'planner_screen.dart';

// Действия с задачами и диалоговые окна PlannerScreen.

extension _PlannerTaskActions on _PlannerScreenState {
  Future<_SeriesAction?> _askSeriesAction({
    required String title,
    required String message,
    required String onlyThisLabel,
    required String followingLabel,
  }) {
    return showDialog<_SeriesAction>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          OutlinedButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_SeriesAction.onlyThis),
            child: Text(onlyThisLabel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_SeriesAction.thisAndFollowing),
            child: Text(followingLabel),
          ),
        ],
      ),
    );
  }

  // Открываем подробную информацию о выбранной задаче.
  // Современное окно просмотра задачи.
  Future<void> _showTaskDetails(PlannerTask task) async {
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final reminderAt = task.scheduledReminderAt;

        final reminderText = task.notificationEnabled && reminderAt != null
            ? '${_formatFullDate(reminderAt)} в ${_formatTime(reminderAt)}'
            : task.notificationEnabled
            ? 'Включено'
            : 'Выключено';

        final accent = task.color;

        Widget infoCard({
          required IconData icon,
          required String label,
          required String value,
          Color? valueColor,
        }) {
          return Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: PlannerStyles.surfaceAlt,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Icon(icon, color: accent, size: 21),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: PlannerStyles.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: TextStyle(
                          color: valueColor ?? PlannerStyles.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Dialog(
          backgroundColor: PlannerStyles.surfaceMuted,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Цветная шапка.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 23, 16, 22),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.13),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 5,
                          height: 55,
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.title,
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w700,
                                  color: PlannerStyles.surfaceAlt,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _detailChip(
                                    task.isImportant
                                        ? 'Важная задача'
                                        : 'Обычная задача',
                                    task.isImportant
                                        ? accent
                                        : PlannerStyles.textSecondary,
                                  ),
                                  _detailChip(
                                    task.isCompleted ? 'Выполнена' : 'В работе',
                                    task.isCompleted
                                        ? PlannerStyles.success
                                        : PlannerStyles.textSecondary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Закрыть',
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: PlannerStyles.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Описание.
                        if (task.description.trim().isNotEmpty) ...[
                           Text(
                            'Описание',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: PlannerStyles.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: PlannerStyles.surfaceAlt,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Text(
                              task.description,
                              style:  TextStyle(
                                color: PlannerStyles.borderStrong,
                                height: 1.5,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                         Text(
                          'Основная информация',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: PlannerStyles.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),

                        Row(
                          children: [
                            Expanded(
                              child: infoCard(
                                icon: Icons.calendar_month_rounded,
                                label: 'Дата',
                                value: _formatFullDate(task.scheduledDateTime),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: infoCard(
                                icon: Icons.access_time_rounded,
                                label: 'Время',
                                value: _formatTime(task.scheduledDateTime),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        infoCard(
                          icon: Icons.person_outline_rounded,
                          label: 'Исполнитель',
                          value: task.owner,
                        ),
                        const SizedBox(height: 10),

                         Text(
                          'Дополнительные настройки',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: PlannerStyles.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),

                        infoCard(
                          icon: Icons.notifications_none_rounded,
                          label: 'Напоминание',
                          value: reminderText,
                        ),
                        const SizedBox(height: 10),

                        infoCard(
                          icon: Icons.repeat_rounded,
                          label: 'Повторение',
                          value: _repeatDescription(task),
                        ),
                      ],
                    ),
                  ),

                  // Панель действий.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.danger,
                          ),
                          onPressed: () =>
                              Navigator.of(dialogContext).pop('delete'),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Удалить'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('Закрыть'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop('toggleComplete'),
                          icon: Icon(
                            task.isCompleted
                                ? Icons.undo_rounded
                                : Icons.check_rounded,
                          ),
                          label: Text(
                            task.isCompleted ? 'Вернуть в работу' : 'Выполнить',
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop('edit'),
                          icon: const Icon(Icons.edit_rounded),
                          label: const Text('Редактировать'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) return;

    // Даём окну просмотра полностью закрыться
    // перед открытием следующего диалога.
    await Future<void>.delayed(const Duration(milliseconds: 250));

    if (!mounted) return;

    if (action == 'edit') {
      await _editTask(task);
    } else if (action == 'delete') {
      await _deleteTask(task);
    } else if (action == 'toggleComplete') {
      await _toggleTaskCompleted(task);
    }
  }

  Widget _detailChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Меняем статус конкретного экземпляра, а не всей серии.
  Future<void> _toggleTaskCompleted(PlannerTask task) async {
    final taskId = task.id;

    if (taskId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось изменить статус: отсутствует ID задачи'),
        ),
      );
      return;
    }

    final completed = !task.isCompleted;

    try {
      await _taskService.setOccurrenceCompleted(task, completed);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            completed ? 'Задача выполнена' : 'Задача возвращена в работу',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка изменения статуса: $error')),
      );
    }
  }

  // Удаляет обычную задачу или выбранную часть повторяющейся серии.
  Future<void> _deleteTask(PlannerTask task) async {
    final taskId = task.id;

    if (taskId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось удалить задачу: отсутствует ID'),
        ),
      );
      return;
    }

    try {
      if (task.repeatType != TaskRepeatType.none) {
        final scope = await _askSeriesAction(
          title: 'Удалить повторяющуюся задачу?',
          message: 'Удалить только это появление или всю серию начиная с этого дня? Прошедшие повторения сохранятся.',
          onlyThisLabel: 'Только это повторение',
          followingLabel: 'Удалить с этого дня',
        );

        if (!mounted || scope == null) return;

        if (scope == _SeriesAction.onlyThis) {
          await _taskService.skipOccurrence(task);
        } else {
          await _taskService.deleteFromOccurrence(task);
        }
      } else {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Удалить задачу?'),
            content: Text(
              'Задача «${task.title}» будет удалена без возможности восстановления.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Отмена'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.danger,
                  foregroundColor: AppTheme.white,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Удалить'),
              ),
            ],
          ),
        );

        if (!mounted || confirmed != true) return;
        await _taskService.deleteTask(taskId);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Задача удалена')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка удаления: $error')));
    }
  }

  // Редактирует обычную задачу или выбранную часть повторяющейся серии.

  // Редактирует обычную задачу или выбранную часть повторяющейся серии.
  Future<void> _editTask(PlannerTask task) async {
    debugPrint('[EDIT] Начало редактирования: ${task.title}');

    _SeriesAction? scope;

    // Для повторяющихся задач сначала уточняем область изменений.
    if (task.repeatType != TaskRepeatType.none) {
      debugPrint('[EDIT] Запрашиваем область изменения серии');

      scope = await _askSeriesAction(
        title: 'Изменить повторяющуюся задачу?',
        message: 'Изменить только это появление или продолжить с этого дня для всех следующих повторений?',
        onlyThisLabel: 'Только это повторение',
        followingLabel: 'Изменить с этого дня',
      );

      if (!mounted || scope == null) {
        debugPrint('[EDIT] Выбор области отменён');
        return;
      }
    }

    debugPrint('[EDIT] Открываем TaskForm');

    PlannerTask? updatedTask;

    try {
      updatedTask = await showDialog<PlannerTask>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        builder: (dialogContext) {
          debugPrint('[EDIT] TaskForm построен');

          return TaskForm(key: UniqueKey(), initialTask: task);
        },
      );

      debugPrint(
        '[EDIT] TaskForm закрыт. '
        'Результат: ${updatedTask?.title ?? "отмена"}',
      );
    } catch (error, stackTrace) {
      debugPrint('[EDIT] ОШИБКА ОТКРЫТИЯ: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка открытия редактирования: $error')),
      );
      return;
    }

    if (!mounted || updatedTask == null) return;

    try {
      debugPrint('[EDIT] Подготавливаем сохранение');

      NotificationPermissionResult? permissionResult;

      if (updatedTask.notificationEnabled) {
        permissionResult = await _prepareNotificationSettings();
      }

      if (task.repeatType == TaskRepeatType.none) {
        await _taskService.updateTask(updatedTask);
      } else if (scope == _SeriesAction.onlyThis) {
        await _taskService.replaceOccurrenceWithOneOff(task, updatedTask);
      } else {
        await _taskService.splitSeriesFromOccurrence(task, updatedTask);
      }

      if (!mounted) return;

      final message = !NotificationService.instance.isSupported
          ? 'Изменения сохранены. Веб-версия не показывает уведомления.'
          : updatedTask.notificationEnabled && permissionResult == null
          ? 'Задача обновлена, но настройка уведомлений не завершена.'
          : updatedTask.notificationEnabled &&
                permissionResult != null &&
                !permissionResult.notificationsGranted
          ? 'Задача обновлена, но разрешение на уведомления не выдано.'
          : updatedTask.notificationEnabled &&
                permissionResult != null &&
                permissionResult.isAndroid &&
                !permissionResult.exactTimingGranted
          ? 'Задача обновлена. Напоминание может прийти с задержкой.'
          : 'Задача обновлена';

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

      debugPrint('[EDIT] Задача успешно обновлена');
    } catch (error, stackTrace) {
      debugPrint('[EDIT] ОШИБКА СОХРАНЕНИЯ: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка обновления: $error')));
    }
  }

  // Переносит задачу на выбранный день, сохраняя время и напоминание.
  Future<void> _moveTaskToDate(PlannerTask task, DateTime targetDate) async {
    final current = task.scheduledDateTime;
    final destination = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      current.hour,
      current.minute,
      current.second,
      current.millisecond,
      current.microsecond,
    );

    if (current.year == destination.year &&
        current.month == destination.month &&
        current.day == destination.day) {
      return;
    }

    final reminder = task.scheduledReminderAt;
    final movedReminder = reminder == null
        ? null
        : PlannerTask.shiftByCalendarDelta(
            base: reminder,
            from: current,
            to: destination,
          );

    final movedTask = PlannerTask(
      id: task.id,
      dateTime: destination,
      title: task.title,
      description: task.description,
      owner: task.owner,
      color: task.color,
      isImportant: task.isImportant,
      isCompleted: task.isCompleted,
      notificationEnabled: task.notificationEnabled,
      reminderAt: movedReminder,
      repeatType: task.repeatType,
      repeatInterval: task.repeatInterval,
      completedOccurrences: task.completedOccurrences,
      skippedOccurrences: task.skippedOccurrences,
      recurrenceEndDate: task.recurrenceEndDate,
    );

    try {
      if (task.repeatType == TaskRepeatType.none) {
        await _taskService.updateTask(movedTask);
      } else {
        final scope = await _askSeriesAction(
          title: 'Перенести повторяющуюся задачу?',
          message: 'Перенести только это повторение или это и все последующие повторения?',
          onlyThisLabel: 'Только это повторение',
          followingLabel: 'Это и все последующие',
        );

        if (!mounted || scope == null) return;

        if (scope == _SeriesAction.onlyThis) {
          await _taskService.replaceOccurrenceWithOneOff(task, movedTask);
        } else {
          await _taskService.splitSeriesFromOccurrence(task, movedTask);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Задача перенесена')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось перенести задачу: $error')),
      );
    }
  }

  // Строка параметров в окне подробностей задачи.
  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Icon(icon, size: 22, color: PlannerStyles.textSecondary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: PlannerStyles.textSecondary),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor ?? PlannerStyles.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _colorHex(Color color) {
    final hex = color.toARGB32().toRadixString(16).padLeft(8, '0');
    return '#${hex.toUpperCase()}';
  }

  String _repeatDescription(PlannerTask task) {
    switch (task.repeatType) {
      case TaskRepeatType.none:
        return 'Не повторять';
      case TaskRepeatType.daily:
        return 'Ежедневно';
      case TaskRepeatType.everyNDays:
        return 'Каждые ${task.repeatInterval} дн.';
      case TaskRepeatType.weekly:
        return 'Каждую неделю';
      case TaskRepeatType.everyNWeeks:
        return 'Каждые ${task.repeatInterval} нед.';
      case TaskRepeatType.monthly:
        return 'Ежемесячно';
      case TaskRepeatType.everyNHours:
        return 'Каждые ${task.repeatInterval} ч.';
    }
  }

  Future<void> _createTask() async {
    final PlannerTask? newTask = await showDialog<PlannerTask>(
      context: context,
      builder: (context) => const TaskForm(),
    );

    if (!mounted || newTask == null) return;

    try {
      NotificationPermissionResult? permissionResult;
      if (newTask.notificationEnabled) {
        permissionResult = await _prepareNotificationSettings();
      }

      await _taskService.addTask(newTask);
      if (!mounted) return;

      final message = newTask.notificationEnabled
          ? _notificationPermissionMessage(permissionResult)
          : 'Задача сохранена';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка сохранения: $error')));
    }
  }

}
