import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/planner_task.dart';
import '../models/task_repeat_type.dart';
import '../services/task_service.dart';
import '../services/task_recurrence.dart';
import '../services/notification_service.dart';
import '../widgets/task_form.dart';
import 'movies_screen.dart';
import 'recepies_screen.dart';
import 'series_screen.dart';
import 'shopping_screen.dart';
import 'settings_screen.dart';

// Названия дней и месяцев на русском языке.
const List<String> _weekdays = [
  'Понедельник',
  'Вторник',
  'Среда',
  'Четверг',
  'Пятница',
  'Суббота',
  'Воскресенье',
];

const List<String> _shortWeekdays = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

const List<String> _months = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];

const List<String> _shortMonths = [
  'янв',
  'фев',
  'мар',
  'апр',
  'май',
  'июн',
  'июл',
  'авг',
  'сен',
  'окт',
  'ноя',
  'дек',
];

// Варианты отображения календаря на узком экране.
enum PlannerMobileView { today, week }

enum TaskAssignee { kora, yukich, both }

enum _SeriesAction { onlyThis, thisAndFollowing }

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final TaskService _taskService = TaskService();

  List<PlannerTask> _tasks = [];
  StreamSubscription<List<PlannerTask>>? _tasksSubscription;

  bool _isLoadingTasks = true;
  String? _tasksError;

  // Какой раздел сейчас открыт.
  String _activeSection = 'План';

  // Какое представление выбрано на узком экране.
  PlannerMobileView _mobileView = PlannerMobileView.today;

  // Фильтры исполнителей. По умолчанию отображаются все задачи.
  final Set<String> _visibleOwners = {'Кора', 'Юкич', 'Оба'};

  // Понедельник выбранной недели. По умолчанию открывается текущая неделя.
  late DateTime _selectedWeekStart;
  bool _existingNotificationPermissionChecked = false;
  bool _notificationPermissionSetupInProgress = false;

  @override
  void initState() {
    super.initState();

    _selectedWeekStart = _startOfWeek(DateTime.now());

    _tasksSubscription = _taskService.watchTasks().listen(
      (tasks) {
        if (!mounted) return;

        setState(() {
          _tasks = tasks;
          _isLoadingTasks = false;
          _tasksError = null;
        });

        unawaited(_syncLocalNotifications(tasks));
        _ensureNotificationPermissionsForExistingTasks(tasks);
      },
      onError: (Object error) {
        if (!mounted) return;

        setState(() {
          _isLoadingTasks = false;
          _tasksError = error.toString();
        });
      },
    );
  }

  Future<void> _confirmSignOut() async {
    final user = FirebaseAuth.instance.currentUser;
    final isWindows =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        content: Text(
          isWindows
              ? 'Вы выйдете из текущего аккаунта. В этой Windows-сборке без MSIX уже запланированные напоминания нельзя гарантированно отменить, поэтому отдельные старые уведомления ещё могут появиться.'
              : 'Вы выйдете из аккаунта ${user?.email ?? ''}. Для продолжения потребуется войти снова.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      await FirebaseAuth.instance.signOut();
      // AuthGate отслеживает authStateChanges и автоматически открывает AuthScreen.
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось выйти из аккаунта: $error')),
      );
    }
  }

  Widget _buildAccountMenu({required bool compact}) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim();
    final accountTitle = displayName != null && displayName.isNotEmpty
        ? displayName
        : 'Аккаунт';

    return PopupMenuButton<String>(
      tooltip: 'Аккаунт',
      onSelected: (value) {
        if (value == 'logout') {
          unawaited(_confirmSignOut());
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: SizedBox(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  accountTitle,
                  style: const TextStyle(
                    color: Color(0xFFD6D6E0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (user?.email != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    user!.email!,
                    style: const TextStyle(
                      color: Color(0xFF9B9BAA),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 19, color: Colors.redAccent),
              SizedBox(width: 10),
              Text('Выйти из аккаунта'),
            ],
          ),
        ),
      ],
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 11 : 14,
          vertical: compact ? 11 : 12,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF191A22),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2D2E39)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.account_circle_outlined,
              size: 21,
              color: Color(0xFFB8ACFF),
            ),
            if (!compact) ...[
              const SizedBox(width: 8),
              const Text('Аккаунт'),
              const SizedBox(width: 5),
              const Icon(Icons.expand_more_rounded, size: 18),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _syncLocalNotifications(List<PlannerTask> tasks) async {
    debugPrint('[NOTIFY] Синхронизация запущена');

    final user = FirebaseAuth.instance.currentUser;

    debugPrint('[NOTIFY] Firebase UID: ${user?.uid ?? "NULL"}');
    debugPrint('[NOTIFY] Загружено задач: ${tasks.length}');

    if (!NotificationService.instance.isSupported) {
      debugPrint('[NOTIFY] Платформа не поддерживается');
      return;
    }

    if (user == null) {
      debugPrint('[NOTIFY] Пользователь не авторизован');
      return;
    }

    try {
      await NotificationService.instance.syncTasks(tasks, userId: user.uid);

      debugPrint('[NOTIFY] Синхронизация завершена');
    } catch (error, stack) {
      debugPrint('[NOTIFY] ОШИБКА: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  // Если в Firestore уже есть задачи с напоминаниями, запрашиваем
  // системные разрешения. Пользователь определяется по Firebase Auth,
  // поэтому отдельного диалога выбора Коры/Юкича нет.
  void _ensureNotificationPermissionsForExistingTasks(List<PlannerTask> tasks) {
    if (!NotificationService.instance.isSupported ||
        _existingNotificationPermissionChecked ||
        _notificationPermissionSetupInProgress ||
        !tasks.any((task) => task.notificationEnabled)) {
      return;
    }

    if (FirebaseAuth.instance.currentUser == null) return;

    _existingNotificationPermissionChecked = true;
    _notificationPermissionSetupInProgress = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final result = await _prepareNotificationSettings();
        if (result?.notificationsGranted == true && mounted) {
          await _syncLocalNotifications(_tasks);
        }
      } catch (error) {
        debugPrint('Не удалось настроить разрешения уведомлений: $error');
      } finally {
        _notificationPermissionSetupInProgress = false;
      }
    });
  }

  // Запрашиваем только системные разрешения Android.
  // Пользователь автоматически определяется через Firebase Auth.
  Future<NotificationPermissionResult?> _prepareNotificationSettings() async {
    if (!NotificationService.instance.isSupported) return null;
    if (FirebaseAuth.instance.currentUser == null) return null;

    return NotificationService.instance.requestPermissions();
  }

  String _notificationPermissionMessage(NotificationPermissionResult? result) {
    if (!NotificationService.instance.isSupported) {
      return 'Задача сохранена. Веб-версия не показывает уведомления, они будут приходить на поддерживаемых устройствах.';
    }
    if (result == null) {
      return 'Задача сохранена, но настройка уведомлений не завершена.';
    }
    if (!result.notificationsGranted) {
      return 'Задача сохранена, но разрешение на уведомления не выдано.';
    }
    if (result.isAndroid && !result.exactTimingGranted) {
      return 'Задача сохранена. Напоминание может прийти с небольшой задержкой, '
          'так как точное время не разрешено Android.';
    }
    return 'Задача сохранена';
  }

  @override
  void dispose() {
    _tasksSubscription?.cancel();
    super.dispose();
  }

  // Разделы, которые будут доступны в верхнем меню.
  static const List<String> _sections = [
    'План',
    'Рецепты',
    'Фильмы',
    'Сериалы',
    'Месяц',
    'Закупка',
  ];

  DateTime get _today {
    final now = DateTime.now();

    return DateTime(now.year, now.month, now.day);
  }

  // Начало выбранной недели - понедельник.
  DateTime get _weekStart => _selectedWeekStart;

  DateTime _startOfWeek(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  // Переключение на соседнюю неделю.
  void _changeWeek(int offset) {
    setState(() {
      _selectedWeekStart = _selectedWeekStart.add(Duration(days: 7 * offset));
    });
  }

  // Возврат к неделе, в которую входит сегодняшний день.
  void _goToCurrentWeek() {
    setState(() {
      _selectedWeekStart = _startOfWeek(_today);
    });
  }

  bool _isToday(DateTime date) {
    return date.year == _today.year &&
        date.month == _today.month &&
        date.day == _today.day;
  }

  String _formatWeekRange(DateTime start) {
    final end = start.add(const Duration(days: 6));
    return '${_formatDate(start)} ${start.year} - '
        '${_formatDate(end)} ${end.year}';
  }

  // Панель перехода между неделями.
  Widget _buildWeekNavigation({required bool compact}) {
    if (compact) {
      return Row(
        children: [
          IconButton(
            tooltip: 'Предыдущая неделя',
            onPressed: () => _changeWeek(-1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              _formatWeekRange(_weekStart),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFD6D6E0),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Следующая неделя',
            onPressed: () => _changeWeek(1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
          IconButton(
            tooltip: 'Перейти к текущей неделе',
            onPressed: _goToCurrentWeek,
            icon: const Icon(Icons.today_rounded),
          ),
        ],
      );
    }

    return Row(
      children: [
        const Text(
          'План недели',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Предыдущая неделя',
          onPressed: () => _changeWeek(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Text(
          _formatWeekRange(_weekStart),
          style: const TextStyle(color: Color(0xFF9B9BAA), fontSize: 13),
        ),
        IconButton(
          tooltip: 'Следующая неделя',
          onPressed: () => _changeWeek(1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        const SizedBox(width: 8),
        TextButton.icon(
          onPressed: _goToCurrentWeek,
          icon: const Icon(Icons.today_rounded, size: 18),
          label: const Text('Сегодня'),
        ),
      ],
    );
  }

  // Включает или отключает отображение категории задач.
  void _toggleOwnerFilter(String owner) {
    setState(() {
      if (_visibleOwners.contains(owner)) {
        _visibleOwners.remove(owner);
      } else {
        _visibleOwners.add(owner);
      }
    });
  }

  Widget _ownerFilterButton(String owner) {
    final isSelected = _visibleOwners.contains(owner);
    return FilterChip(
      label: Text(owner == 'Оба' ? 'Общие' : owner),
      selected: isSelected,
      onSelected: (_) => _toggleOwnerFilter(owner),
      showCheckmark: true,
      checkmarkColor: const Color(0xFF181622),
      selectedColor: const Color(0xFFB8ACFF),
      backgroundColor: const Color(0xFF191A22),
      side: BorderSide(
        color: isSelected ? const Color(0xFFB8ACFF) : const Color(0xFF353641),
      ),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF181622) : const Color(0xFFD6D6E0),
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  // Компактная строка фильтров для мобильного и широкого экранов.
  Widget _buildAssigneeFilters({bool compact = false}) {
    return SizedBox(
      height: compact ? 42 : 48,
      child: Row(
        children: [
          Text(
            'Задачи:',
            style: TextStyle(
              color: const Color(0xFF9B9BAA),
              fontWeight: FontWeight.w600,
              fontSize: compact ? 12 : 14,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ownerFilterButton('Кора'),
                  const SizedBox(width: 6),
                  _ownerFilterButton('Юкич'),
                  const SizedBox(width: 6),
                  _ownerFilterButton('Оба'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Получаем задачи на день с учётом выбранных фильтров.
  List<PlannerTask> _tasksForDay(DateTime date) {
    return TaskRecurrence.occurrencesForDay(
      _tasks,
      date,
    ).where((task) => _visibleOwners.contains(task.owner)).toList();
  }

  // Спрашиваем, к какой части серии применить действие.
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
              color: const Color(0xFF20212A),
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
                        style: const TextStyle(
                          color: Color(0xFF9293A2),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: TextStyle(
                          color: valueColor ?? const Color(0xFFE5E5EC),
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
          backgroundColor: const Color(0xFF25262F),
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
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFF2F1F8),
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
                                        : const Color(0xFF777987),
                                  ),
                                  _detailChip(
                                    task.isCompleted ? 'Выполнена' : 'В работе',
                                    task.isCompleted
                                        ? const Color(0xFF78DCCB)
                                        : const Color(0xFF9B9BAA),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Закрыть',
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFFB8B8C5),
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
                          const Text(
                            'Описание',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB8B8C5),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: const Color(0xFF20212A),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Text(
                              task.description,
                              style: const TextStyle(
                                color: Color(0xFFE0E0E8),
                                height: 1.5,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        const Text(
                          'Основная информация',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB8B8C5),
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

                        const Text(
                          'Дополнительные настройки',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB8B8C5),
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
                            foregroundColor: Colors.redAccent,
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
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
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
            child: Icon(icon, size: 22, color: const Color(0xFF9B9BAA)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF9B9BAA)),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor ?? const Color(0xFFD6D6E0),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Выбираем расположение элементов по ширине окна,
            // а не по типу устройства.
            debugPrint('Ширина экрана: ${constraints.maxWidth}');
            final bool isCompact = constraints.maxWidth < 1050;
            final bool isPhone = constraints.maxWidth < 600;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                isPhone ? 12 : (isCompact ? 16 : 26),
                isPhone ? 8 : (isCompact ? 16 : 26),
                isPhone ? 12 : (isCompact ? 16 : 26),
                isPhone ? 8 : (isCompact ? 16 : 26),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(isCompact, isPhone: isPhone),

                  SizedBox(height: isPhone ? 12 : 22),

                  _buildSectionMenu(compact: isPhone),

                  SizedBox(height: isPhone ? 12 : 22),

                  // Оставшееся место занимает содержимое страницы.
                  Expanded(child: _buildActiveSection(isCompact)),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: _activeSection == 'План'
          ? (MediaQuery.sizeOf(context).width < 600
                ? FloatingActionButton(
                    tooltip: 'Создать задачу',
                    onPressed: _createTask,
                    child: const Icon(Icons.add),
                  )
                : FloatingActionButton.extended(
                    onPressed: _createTask,
                    icon: const Icon(Icons.add),
                    label: const Text('Создать задачу'),
                  ))
          : null,
    );
  }

  // Выбираем страницу для отображения.
  Widget _buildActiveSection(bool isCompact) {
    // Показываем загрузку, пока получаем задачи из Firestore.
    if (_activeSection == 'План' && _isLoadingTasks) {
      return const Center(child: CircularProgressIndicator());
    }

    // Показываем понятное сообщение при ошибке чтения базы.
    if (_activeSection == 'План' && _tasksError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Не удалось загрузить задачи.\n$_tasksError',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // Если выбран план, показываем фильтры и соответствующий календарь.
    if (_activeSection == 'План') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAssigneeFilters(compact: isCompact),
          SizedBox(height: isCompact ? 4 : 12),
          Expanded(
            child: isCompact ? _buildMobilePlanner() : _buildDesktopWeek(),
          ),
        ],
      );
    }

    // Если выбрали закупку.
    if (_activeSection == 'Закупка') {
      return const ShoppingScreen();
    } else if (_activeSection == 'Фильмы') {
      return const MoviesScreen();
    } else if (_activeSection == 'Сериалы') {
      return const SeriesScreen();
    } else if (_activeSection == 'Рецепты') {
      return const RecepiesScreen();
    }

    // Для остальных разделов пока показываем заглушку.
    return _buildPlaceholder();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  // Верхняя часть страницы: название и дата.
  Widget _buildHeader(bool isCompact, {bool isPhone = false}) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            'assets/images/dailytracker_logo.png',
            width: isPhone ? 38 : (isCompact ? 46 : 56),
            height: isPhone ? 38 : (isCompact ? 46 : 56),
            fit: BoxFit.cover,
          ),
        ),

        SizedBox(width: isPhone ? 9 : 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Наш ежедневник',
                style: TextStyle(
                  fontSize: isPhone ? 18 : (isCompact ? 22 : 30),
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: isPhone ? 2 : 4),
              Text(
                'Общие планы Коры и Юкича',
                style: TextStyle(
                  fontSize: isPhone ? 10 : (isCompact ? 12 : 14),
                  color: const Color(0xFF9B9BAA),
                ),
              ),
            ],
          ),
        ),

        if (!isCompact)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF191A22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF2D2E39)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.today_rounded,
                  size: 22,
                  color: Color(0xFFB8ACFF),
                ),
                const SizedBox(width: 8),
                Text(_formatDate(_today)),
              ],
            ),
          ),

        IconButton(
          tooltip: 'Настройки',
          onPressed: _openSettings,
          icon: const Icon(Icons.settings_outlined, color: Color(0xFFB8ACFF)),
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFF191A22),
            side: const BorderSide(color: Color(0xFF2D2E39)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.all(12),
          ),
        ),
        const SizedBox(width: 10),
        _buildAccountMenu(compact: isCompact),
      ],
    );
  }

  // Верхнее меню. Каждый пункт переключает текущий раздел.
  Widget _buildSectionMenu({bool compact = false}) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _sections.map((section) {
          final bool isSelected = _activeSection == section;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() {
                  _activeSection = section;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 14 : 18,
                  vertical: compact ? 9 : 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFB8ACFF)
                      : const Color(0xFF191A22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFB8ACFF)
                        : const Color(0xFF2D2E39),
                  ),
                ),
                child: Text(
                  section,
                  style: TextStyle(
                    fontSize: compact ? 13 : 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF181622)
                        : const Color(0xFFD6D6E0),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // Недельный календарь для широкого экрана.
  Widget _buildDesktopWeek() {
    final DateTime start = _weekStart;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildWeekNavigation(compact: false),

        const SizedBox(height: 16),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(7, (index) {
              final date = start.add(Duration(days: index));

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index == 6 ? 0 : 8),
                  child: _DayColumn(
                    date: date,
                    tasks: _tasksForDay(date),
                    isToday: _isToday(date),
                    onTaskTap: _showTaskDetails,
                    onTaskCompletedChange: _toggleTaskCompleted,
                    onTaskDrop: _moveTaskToDate,
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  // Переключение между сегодняшним днём и неделей.
  // Этот вариант используется на узких экранах.
  Widget _buildMobilePlanner() {
    return Column(
      children: [
        Row(
          children: [
            _mobileViewButton(
              label: 'Сегодня',
              icon: Icons.today_rounded,
              selected: _mobileView == PlannerMobileView.today,
              onPressed: () {
                setState(() {
                  _mobileView = PlannerMobileView.today;
                });
              },
            ),

            const SizedBox(width: 10),

            _mobileViewButton(
              label: 'Неделя',
              icon: Icons.view_week_rounded,
              selected: _mobileView == PlannerMobileView.week,
              onPressed: () {
                setState(() {
                  _mobileView = PlannerMobileView.week;
                });
              },
            ),
          ],
        ),

        if (_mobileView == PlannerMobileView.week) ...[
          const SizedBox(height: 10),
          _buildWeekNavigation(compact: true),
        ],

        const SizedBox(height: 10),

        Expanded(
          child: _mobileView == PlannerMobileView.today
              ? _buildTodayList()
              : _buildMobileWeek(),
        ),
      ],
    );
  }

  // Одна из двух кнопок мобильного переключателя.
  Widget _mobileViewButton({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: selected
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(label),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB8ACFF),
                foregroundColor: const Color(0xFF181622),
                padding: const EdgeInsets.symmetric(vertical: 9),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFD6D6E0),
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: Color(0xFF343542)),
              ),
            ),
    );
  }

  // Список задач на сегодняшний день.
  Widget _buildTodayList() {
    final tasks = _tasksForDay(_today);

    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        Text(
          'Сегодня',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700, fontSize: 24),
        ),

        const SizedBox(height: 3),

        Text(
          _formatFullDate(_today),
          style: const TextStyle(color: Color(0xFF9B9BAA)),
        ),

        const SizedBox(height: 12),

        const Text(
          'Задачи на день',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),

        const SizedBox(height: 8),

        if (tasks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'На сегодня пока нет задач.',
              style: TextStyle(color: Color(0xFF9B9BAA)),
            ),
          )
        else
          ...tasks.map(
            (task) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TaskCard(
                task: task,
                compact: false,
                onTap: () => _showTaskDetails(task),
                onToggleCompleted: () => _toggleTaskCompleted(task),
              ),
            ),
          ),
      ],
    );
  }

  // Недельный план на узком экране.
  // Дни располагаются вертикально, поэтому не становятся слишком узкими.
  Widget _buildMobileWeek() {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: 7,
      separatorBuilder: (context, index) {
        return const SizedBox(height: 10);
      },
      itemBuilder: (context, index) {
        final date = _weekStart.add(Duration(days: index));

        return _MobileDayCard(
          date: date,
          tasks: _tasksForDay(date),
          isToday: _isToday(date),
          onTaskTap: _showTaskDetails,
          onTaskCompletedChange: _toggleTaskCompleted,
          onTaskDrop: _moveTaskToDate,
        );
      },
    );
  }

  // Пока остальные разделы показывают заглушку.
  // Сюда позже добавим реальные экраны рецептов, фильмов и месяца.
  Widget _buildPlaceholder() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF191A22),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFF2D2E39)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.construction_rounded,
                size: 42,
                color: Color(0xFFB8ACFF),
              ),

              const SizedBox(height: 16),

              Text(
                _activeSection,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Этот раздел пока в разработке. '
                'Сначала создадим основной ежедневник.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF9B9BAA), height: 1.5),
              ),

              const SizedBox(height: 22),

              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _activeSection = 'План';
                  });
                },
                icon: const Icon(Icons.calendar_month_rounded),
                label: const Text('Вернуться к плану'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Отдельная карточка дня для недельного календаря на компьютере.
class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.date,
    required this.tasks,
    required this.isToday,
    required this.onTaskTap,
    required this.onTaskCompletedChange,
    required this.onTaskDrop,
  });

  final DateTime date;
  final List<PlannerTask> tasks;
  final bool isToday;
  final ValueChanged<PlannerTask> onTaskTap;
  final ValueChanged<PlannerTask> onTaskCompletedChange;
  final Future<void> Function(PlannerTask, DateTime) onTaskDrop;

  @override
  Widget build(BuildContext context) {
    return DragTarget<PlannerTask>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) => onTaskDrop(details.data, date),
      builder: (context, candidates, rejected) => Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF171820),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isToday
                    ? const Color(0xFF9B8CFF)
                    : const Color(0xFF2A2B35),
                width: isToday ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _shortWeekdays[date.weekday - 1],
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isToday
                                    ? const Color(0xFFB8ACFF)
                                    : const Color(0xFFD6D6E0),
                              ),
                            ),
                          ),
                          if (isToday)
                            const Icon(
                              Icons.circle,
                              size: 9,
                              color: Color(0xFFB8ACFF),
                            ),
                        ],
                      ),

                      const SizedBox(height: 4),

                      Text(
                        '${date.day} ${_shortMonths[date.month - 1]}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9B9BAA),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, color: Color(0xFF2A2B35)),

                Expanded(
                  child: tasks.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'Нет задач',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF767786),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(7),
                          child: Column(
                            children: tasks.map((task) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 7),
                                child: _TaskCard(
                                  task: task,
                                  compact: true,
                                  onTap: () => onTaskTap(task),
                                  onToggleCompleted: () =>
                                      onTaskCompletedChange(task),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (candidates.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFB8ACFF).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFB8ACFF),
                      width: 2,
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

// Карточка дня для недельного списка на телефоне.
class _MobileDayCard extends StatelessWidget {
  const _MobileDayCard({
    required this.date,
    required this.tasks,
    required this.isToday,
    required this.onTaskTap,
    required this.onTaskCompletedChange,
    required this.onTaskDrop,
  });

  final DateTime date;
  final List<PlannerTask> tasks;
  final bool isToday;
  final ValueChanged<PlannerTask> onTaskTap;
  final ValueChanged<PlannerTask> onTaskCompletedChange;
  final Future<void> Function(PlannerTask, DateTime) onTaskDrop;

  @override
  Widget build(BuildContext context) {
    return DragTarget<PlannerTask>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) => onTaskDrop(details.data, date),
      builder: (context, candidates, rejected) => Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF191A22),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isToday
                    ? const Color(0xFF9B8CFF)
                    : const Color(0xFF2D2E39),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_weekdays[date.weekday - 1]}, '
                        '${_formatDate(date)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    if (isToday)
                      const Text(
                        'СЕГОДНЯ',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFFB8ACFF),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 12),

                if (tasks.isEmpty)
                  const Text(
                    'Нет запланированных задач',
                    style: TextStyle(color: Color(0xFF858594), fontSize: 12),
                  )
                else
                  ...tasks.map(
                    (task) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _TaskCard(
                        task: task,
                        compact: false,
                        onTap: () => onTaskTap(task),
                        onToggleCompleted: () => onTaskCompletedChange(task),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (candidates.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFB8ACFF).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFB8ACFF),
                      width: 2,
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

// Отдельный виджет задачи, который используется в двух календарях.
class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.compact,
    required this.onTap,
    required this.onToggleCompleted,
  });

  final PlannerTask task;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback onToggleCompleted;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(compact ? 9 : 12),
          decoration: BoxDecoration(
            color: task.color.withValues(alpha: task.isCompleted ? 0.06 : 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: task.color.withValues(alpha: 0.35)),
          ),
          // Кнопка выполнения вынесена из потока разметки через Stack.
          // Поэтому её размер больше не увеличивает высоту строки со временем
          // и не сдвигает название задачи вниз.
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        color: task.color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    SizedBox(width: compact ? 8 : 10),
                    Expanded(
                      child: Padding(
                        // Оставляем место справа под кнопку-галочку.
                        padding: EdgeInsets.only(right: compact ? 34 : 38),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _formatTime(task.scheduledDateTime),
                                    style: TextStyle(
                                      color: task.color,
                                      fontSize: compact ? 13 : 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (task.isImportant)
                                  Icon(
                                    Icons.star_rounded,
                                    size: compact ? 21 : 18,
                                    color: task.color,
                                  ),
                              ],
                            ),
                            SizedBox(height: compact ? 4 : 5),
                            Text(
                              task.title,
                              maxLines: compact ? 3 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: compact ? 15 : 14,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                                color: task.isCompleted
                                    ? const Color(0xFF9B9BAA)
                                    : null,
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                            if (!compact) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_outline_rounded,
                                    size: 18,
                                    color: Color(0xFF9B9BAA),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    task.owner,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFBDBDCA),
                                    ),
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
              Positioned(
                top: -8,
                right: -8,
                child: SizedBox(
                  width: compact ? 32 : 34,
                  height: compact ? 32 : 34,
                  child: IconButton(
                    onPressed: onToggleCompleted,
                    tooltip: task.isCompleted
                        ? 'Вернуть в работу'
                        : 'Отметить выполненной',
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 34,
                      height: 34,
                    ),
                    iconSize: compact ? 23 : 22,
                    icon: Icon(
                      task.isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: task.isCompleted
                          ? const Color(0xFF78DCCB)
                          : const Color(0xFF9B9BAA),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return LongPressDraggable<PlannerTask>(
      data: task,
      delay: const Duration(milliseconds: 180),
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          width: compact ? 220 : 280,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: task.color.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: task.color, width: 1.5),
          ),
          child: Text(
            task.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFE5E5EC),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: card),
      child: card,
    );
  }
}

String _formatTime(DateTime dateTime) {
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');

  return '$hour:$minute';
}

// Вспомогательные функции форматирования дат.
String _formatDate(DateTime date) {
  return '${date.day} ${_months[date.month - 1]}';
}

String _formatFullDate(DateTime date) {
  return '${_weekdays[date.weekday - 1]}, '
      '${date.day} ${_months[date.month - 1]}';
}
