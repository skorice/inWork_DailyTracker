import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/planner_task.dart';
import '../models/task_repeat_type.dart';
import '../services/task_service.dart';
import '../services/task_recurrence.dart';
import '../services/notification_service.dart';
import '../theme/planner_styles.dart';
import '../widgets/task_form.dart';
import 'movies_screen.dart';
import 'recepies_screen.dart';
import 'series_screen.dart';
import 'shopping_screen.dart';
import 'settings_screen.dart';

import '../theme/theme_controller.dart';

part 'planner_date_utils.dart';
part 'planner_task_actions.dart';
part 'planner_calendar_widgets.dart';
part 'planner_task_card.dart';
part 'planner_month_calendar.dart';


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

  // День, выбранный свайпами в мобильном режиме «Сегодня».
  late DateTime _selectedTodayDate;

  // Месяц, отображаемый во вкладке календаря.
  late DateTime _monthCursor;

  // Фильтры исполнителей. По умолчанию отображаются все задачи.
  final Set<String> _visibleOwners = {'Кора', 'Юкич', 'Оба'};

  // Понедельник выбранной недели. По умолчанию открывается текущая неделя.
  late DateTime _selectedWeekStart;
  bool _existingNotificationPermissionChecked = false;
  bool _notificationPermissionSetupInProgress = false;

  @override
  void initState() {
    super.initState();

      themeController.addListener(_handleThemeChanged);

      _selectedWeekStart = _startOfWeek(DateTime.now());
      _selectedTodayDate = _today;
      final now = DateTime.now();
      _monthCursor = DateTime(now.year, now.month, 1);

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
                  style: TextStyle(
                    color: PlannerStyles.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (user?.email != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    user!.email!,
                    style: TextStyle(
                      color: PlannerStyles.textSecondary,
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
              Icon(Icons.logout_rounded, size: 19, color: AppTheme.danger),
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
          color: PlannerStyles.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PlannerStyles.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_circle_outlined,
              size: 21,
              color: PlannerStyles.accent,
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

void _handleThemeChanged() {
  if (!mounted) return;
  setState(() {});
}
  @override
void dispose() {
  themeController.removeListener(_handleThemeChanged);
  _tasksSubscription?.cancel();
  super.dispose();
}

  // Разделы, которые будут доступны в верхнем меню.
  static const List<String> _sections = [
    'План',
    'Месяц',
    'Рецепты',
    'Фильмы',
    'Сериалы',
    'Закупка',
  ];

  DateTime get _today {
    final now = DateTime.now();

    return DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int offset) {
    setState(() {
      _monthCursor = DateTime(_monthCursor.year, _monthCursor.month + offset, 1);
    });
  }

  void _goToCurrentMonth() {
    final now = DateTime.now();
    setState(() {
      _monthCursor = DateTime(now.year, now.month, 1);
    });
  }

  void _selectMonthDate(DateTime date) {
    setState(() {
      _selectedTodayDate = date;
      _selectedWeekStart = _startOfWeek(date);
      _activeSection = 'План';
      _mobileView = PlannerMobileView.today;
    });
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
              style: TextStyle(
                color: PlannerStyles.text,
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
          style: TextStyle(color: PlannerStyles.textSecondary, fontSize: 13),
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
      checkmarkColor: PlannerStyles.onAccent,
      selectedColor: PlannerStyles.accent,
      backgroundColor: PlannerStyles.surface,
      side: BorderSide(
        color: isSelected ? PlannerStyles.accent : PlannerStyles.borderStrong,
      ),
      labelStyle: TextStyle(
        color: isSelected ? PlannerStyles.onAccent : PlannerStyles.text,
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
              color: PlannerStyles.textSecondary,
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

    // Месячный календарь с количеством задач на каждый день.
    if (_activeSection == 'Месяц') {
      if (_isLoadingTasks) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_tasksError != null) {
        return Center(
          child: Text('Не удалось загрузить задачи.\n$_tasksError', textAlign: TextAlign.center),
        );
      }
      return _buildMonthCalendar();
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
                  color: PlannerStyles.textSecondary,
                ),
              ),
            ],
          ),
        ),

        if (!isCompact)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: PlannerStyles.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PlannerStyles.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.today_rounded,
                  size: 22,
                  color: PlannerStyles.accent,
                ),
                const SizedBox(width: 8),
                Text(_formatDate(_today)),
              ],
            ),
          ),

        IconButton(
          tooltip: 'Настройки',
          onPressed: _openSettings,
          icon: Icon(Icons.settings_outlined, color: PlannerStyles.accent),
          style: IconButton.styleFrom(
            backgroundColor: PlannerStyles.surface,
            side: BorderSide(color: PlannerStyles.border),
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
                      ? PlannerStyles.accent
                      : PlannerStyles.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? PlannerStyles.accent
                        : PlannerStyles.border,
                  ),
                ),
                child: Text(
                  section,
                  style: TextStyle(
                    fontSize: compact ? 13 : 14,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? PlannerStyles.onAccent
                        : PlannerStyles.text,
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
                backgroundColor: PlannerStyles.accent,
                foregroundColor: PlannerStyles.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 9),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: PlannerStyles.text,
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: PlannerStyles.borderStrong),
              ),
            ),
    );
  }

  // Переключение дня в мобильном списке.
  // Отрицательное смещение - предыдущий день, положительное - следующий.
  void _changeSelectedTodayDate(int offset) {
    setState(() {
      _selectedTodayDate = _selectedTodayDate.add(Duration(days: offset));
    });
  }

  bool get _isSelectedToday =>
      _selectedTodayDate.year == _today.year &&
      _selectedTodayDate.month == _today.month &&
      _selectedTodayDate.day == _today.day;

  String get _selectedTodayTitle {
    if (_isSelectedToday) return 'Сегодня';

    final yesterday = _today.subtract(const Duration(days: 1));
    if (_selectedTodayDate.year == yesterday.year &&
        _selectedTodayDate.month == yesterday.month &&
        _selectedTodayDate.day == yesterday.day) {
      return 'Вчера';
    }

    final tomorrow = _today.add(const Duration(days: 1));
    if (_selectedTodayDate.year == tomorrow.year &&
        _selectedTodayDate.month == tomorrow.month &&
        _selectedTodayDate.day == tomorrow.day) {
      return 'Завтра';
    }

    return _formatDate(_selectedTodayDate);
  }

  // Список задач на выбранный день. На мобильном дни переключаются свайпом.
  Widget _buildTodayList() {
    final tasks = _tasksForDay(_selectedTodayDate);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;

        if (velocity < -150) {
          // Свайп влево - следующий день.
          _changeSelectedTodayDate(1);
        } else if (velocity > 150) {
          // Свайп вправо - предыдущий день.
          _changeSelectedTodayDate(-1);
        }
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  _selectedTodayTitle,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700, fontSize: 24),
                ),
              ),
              if (!_isSelectedToday)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedTodayDate = _today;
                    });
                  },
                  icon: const Icon(Icons.today_rounded, size: 18),
                  label: const Text('Сегодня'),
                ),
            ],
          ),

          const SizedBox(height: 3),

          Text(
            _formatFullDate(_selectedTodayDate),
            style: TextStyle(color: PlannerStyles.textSecondary),
          ),

          const SizedBox(height: 12),

          const Text(
            'Задачи на день',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 8),

          if (tasks.isEmpty)
             Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'На этот день пока нет задач.',
                style: TextStyle(color: PlannerStyles.textSecondary),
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
      ),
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
            color: PlannerStyles.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: PlannerStyles.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.construction_rounded,
                size: 42,
                color: PlannerStyles.accent,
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

               Text(
                'Этот раздел пока в разработке. '
                'Сначала создадим основной ежедневник.',
                textAlign: TextAlign.center,
                style: TextStyle(color: PlannerStyles.textSecondary, height: 1.5),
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

