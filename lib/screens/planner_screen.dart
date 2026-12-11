import 'dart:async';

import 'package:flutter/material.dart';

import '../models/planner_task.dart';
import '../models/task_repeat_type.dart';
import '../services/task_service.dart';
import '../widgets/task_form.dart';
import 'movies_screen.dart';
import 'recepies_screen.dart';
import 'series_screen.dart';
import 'shopping_screen.dart';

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

const List<String> _shortWeekdays = [
  'ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС',
];

const List<String> _months = [
  'января', 'февраля', 'марта', 'апреля',
  'мая', 'июня', 'июля', 'августа',
  'сентября', 'октября', 'ноября', 'декабря',
];

const List<String> _shortMonths = [
  'янв', 'фев', 'мар', 'апр', 'май', 'июн',
  'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
];

// Варианты отображения календаря на узком экране.
enum PlannerMobileView {
  today,
  week,
}
enum TaskAssignee {
  kora,
  yukich,
  both,
}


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

  @override
  void initState() {
    super.initState();

    _tasksSubscription = _taskService.watchTasks().listen(
      (tasks) {
        if (!mounted) return;

        setState(() {
          _tasks = tasks;
          _isLoadingTasks = false;
          _tasksError = null;
        });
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
    'Закупка'
  ];

  DateTime get _today {
    final now = DateTime.now();

    return DateTime(now.year, now.month, now.day);
  }

  // Начало текущей недели - понедельник.
  DateTime get _weekStart {
    return _today.subtract(
      Duration(days: _today.weekday - 1),
    );
  }
  // Возвращаем задачи из Firestore для конкретного дня недели.
  List<PlannerTask> _tasksForDay(DateTime date) {
    return _tasks.where((task) {
      return task.dateTime.year == date.year &&
          task.dateTime.month == date.month &&
          task.dateTime.day == date.day;
    }).toList();
  }

  // Открываем подробную информацию о выбранной задаче.
  Future<void> _showTaskDetails(PlannerTask task) async {
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final reminderText = task.notificationEnabled && task.reminderAt != null
            ? '${_formatFullDate(task.reminderAt!)} в '
                '${_formatTime(task.reminderAt!)}'
            : task.notificationEnabled
                ? 'Включено'
                : 'Выключено';

        return AlertDialog(
          title: Row(
            children: [
              Container(
                width: 10,
                height: 34,
                decoration: BoxDecoration(
                  color: task.color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(task.title)),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (task.description.trim().isNotEmpty) ...[
                    Text(
                      'Описание',
                      style: Theme.of(dialogContext)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      task.description,
                      style: const TextStyle(
                        color: Color(0xFFD6D6E0),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  _detailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Дата',
                    value: _formatFullDate(task.dateTime),
                  ),
                  _detailRow(
                    icon: Icons.access_time_rounded,
                    label: 'Время',
                    value: _formatTime(task.dateTime),
                  ),
                  _detailRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Исполнитель',
                    value: task.owner,
                  ),
                  _detailRow(
                    icon: Icons.palette_outlined,
                    label: 'Цвет',
                    value: _colorHex(task.color),
                    valueColor: task.color,
                  ),
                  _detailRow(
                    icon: Icons.star_outline_rounded,
                    label: 'Важность',
                    value: task.isImportant
                        ? 'Важная задача'
                        : 'Обычная задача',
                    valueColor: task.isImportant ? task.color : null,
                  ),
                  _detailRow(
                    icon: Icons.notifications_none_rounded,
                    label: 'Напоминание',
                    value: reminderText,
                  ),
                  _detailRow(
                    icon: Icons.repeat_rounded,
                    label: 'Повторение',
                    value: _repeatDescription(task),
                  ),
                  _detailRow(
                    icon: task.isCompleted
                        ? Icons.check_circle_outline_rounded
                        : Icons.radio_button_unchecked_rounded,
                    label: 'Статус',
                    value: task.isCompleted ? 'Выполнена' : 'В работе',
                    valueColor: task.isCompleted
                        ? const Color(0xFF78DCCB)
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Colors.redAccent,
              ),
              onPressed: () => Navigator.of(dialogContext).pop('delete'),
              icon: const Icon(Icons.delete_outline),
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
                task.isCompleted ? Icons.undo_rounded : Icons.check_rounded,
              ),
              label: Text(
                task.isCompleted ? 'Вернуть в работу' : 'Выполнить',
              ),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop('edit'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Редактировать'),
            ),
          ],
        );
      },
    );

    if (!mounted || action == null) return;

    if (action == 'edit') {
      await _editTask(task);
    } else if (action == 'delete') {
      await _deleteTask(task);
    } else if (action == 'toggleComplete') {
      await _toggleTaskCompleted(task);
    }
  }

  // Меняем статус выполнения и сохраняем его в Firestore.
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
      await _taskService.setCompleted(taskId, completed);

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

  // Удаляем задачу только после дополнительного подтверждения.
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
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
        );
      },
    );

    if (!mounted || confirmed != true) return;

    try {
      await _taskService.deleteTask(taskId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Задача удалена')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка удаления: $error')),
      );
    }
  }

  // Открываем форму с заполненными данными и обновляем тот же документ.
  Future<void> _editTask(PlannerTask task) async {
    final updatedTask = await showDialog<PlannerTask>(
      context: context,
      builder: (dialogContext) => TaskForm(initialTask: task),
    );

    if (!mounted || updatedTask == null) return;

    try {
      await _taskService.updateTask(updatedTask);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Задача обновлена')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка обновления: $error')),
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
            child: Icon(
              icon,
              size: 22,
              color: const Color(0xFF9B9BAA),
            ),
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

            return Padding(
              padding: EdgeInsets.all(isCompact ? 16 : 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(isCompact),

                  const SizedBox(height: 22),

                  _buildSectionMenu(),

                  const SizedBox(height: 22),

                  // Оставшееся место занимает содержимое страницы.
                  Expanded(
                      child: _buildActiveSection(isCompact),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: _activeSection == 'План'
          ? FloatingActionButton.extended(
              onPressed: () async {
                final PlannerTask? newTask = await showDialog<PlannerTask>(
                  context: context,
                  builder: (context) => const TaskForm(),
                );

                if (!mounted || newTask == null) return;

                try {
                  await _taskService.addTask(newTask);

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Задача сохранена'),
                    ),
                  );
                } catch (error) {
                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ошибка сохранения: $error'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Создать задачу'),
            )
          : null,
    );
  }

  // Выбираем страницу для отображения.
  Widget _buildActiveSection(bool isCompact) {
    // Показываем загрузку, пока получаем задачи из Firestore.
    if (_activeSection == 'План' && _isLoadingTasks) {
      return const Center(
        child: CircularProgressIndicator(),
      );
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

    // Если выбрали план.
    if (_activeSection == 'План') {
      if (isCompact) {
        return _buildMobilePlanner();
      } else {
        return _buildDesktopWeek();
      }
    }

    // Если выбрали закупку.
    if (_activeSection == 'Закупка') {
      return const ShoppingScreen();
    }
    else if (_activeSection == 'Фильмы') {
      return const MoviesScreen();
    }
    else if (_activeSection == 'Сериалы') {
      return const SeriesScreen();
    }
    else if (_activeSection == 'Рецепты') {
      return const RecepiesScreen();
    }

    // Для остальных разделов пока показываем заглушку.
    return _buildPlaceholder();
  }

  // Верхняя часть страницы: название и дата.
  Widget _buildHeader(bool isCompact) {
    return Row(
      children: [
        Container(
          width: isCompact ? 46 : 56,
          height: isCompact ? 46 : 56,
          decoration: BoxDecoration(
            color: const Color(0xFF29263D),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.calendar_month_rounded,
            size: isCompact ? 25 : 30,
            color: const Color(0xFFB8ACFF),
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Наш ежедневник',
                style: TextStyle(
                  fontSize: isCompact ? 22 : 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Общие планы Коры и Юкича',
                style: TextStyle(
                  fontSize: isCompact ? 12 : 14,
                  color: const Color(0xFF9B9BAA),
                ),
              ),
            ],
          ),
        ),

        if (!isCompact)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF191A22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFF2D2E39),
              ),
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
      ],
    );
  }

  // Верхнее меню. Каждый пункт переключает текущий раздел.
  Widget _buildSectionMenu() {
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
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
                    fontWeight: isSelected
                        ? FontWeight.w700
                        : FontWeight.w500,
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
    final DateTime end = start.add(const Duration(days: 6));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'План недели',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${_formatDate(start)} - ${_formatDate(end)}',
              style: const TextStyle(
                color: Color(0xFF9B9BAA),
                fontSize: 13,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(7, (index) {
              final date = start.add(Duration(days: index));

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == 6 ? 0 : 8,
                  ),
                  child: _DayColumn(
                    date: date,
                    tasks: _tasksForDay(date),
                    isToday: index == _today.weekday - 1,
                    onTaskTap: _showTaskDetails,
                    onTaskCompletedChange: _toggleTaskCompleted,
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

        const SizedBox(height: 20),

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
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFD6D6E0),
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(
                  color: Color(0xFF343542),
                ),
              ),
            ),
    );
  }

  // Список задач на сегодняшний день.
  Widget _buildTodayList() {
    final tasks = _tasksForDay(_today);

    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Text(
          'Сегодня',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),

        const SizedBox(height: 6),

        Text(
          _formatFullDate(_today),
          style: const TextStyle(
            color: Color(0xFF9B9BAA),
          ),
        ),

        const SizedBox(height: 22),

        const Text(
          'Задачи на день',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 12),

        if (tasks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'На сегодня пока нет задач.',
              style: TextStyle(
                color: Color(0xFF9B9BAA),
              ),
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
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: 7,
      separatorBuilder: (context, index) {
        return const SizedBox(height: 10);
      },
      itemBuilder: (context, index) {
        final date = _weekStart.add(Duration(days: index));

        return _MobileDayCard(
          date: date,
          tasks: _tasksForDay(date),
          isToday: index == _today.weekday - 1,
          onTaskTap: _showTaskDetails,
          onTaskCompletedChange: _toggleTaskCompleted,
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
            border: Border.all(
              color: const Color(0xFF2D2E39),
            ),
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
                style: TextStyle(
                  color: Color(0xFF9B9BAA),
                  height: 1.5,
                ),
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
  });

  final DateTime date;
  final List<PlannerTask> tasks;
  final bool isToday;
  final ValueChanged<PlannerTask> onTaskTap;
  final ValueChanged<PlannerTask> onTaskCompletedChange;

  @override
  Widget build(BuildContext context) {
    return Container(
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

          const Divider(
            height: 1,
            color: Color(0xFF2A2B35),
          ),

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
  });

  final DateTime date;
  final List<PlannerTask> tasks;
  final bool isToday;
  final ValueChanged<PlannerTask> onTaskTap;
  final ValueChanged<PlannerTask> onTaskCompletedChange;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              style: TextStyle(
                color: Color(0xFF858594),
                fontSize: 12,
              ),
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
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(compact ? 9 : 12),
          decoration: BoxDecoration(
            color: task.color.withValues(
              alpha: task.isCompleted ? 0.06 : 0.12,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: task.color.withValues(alpha: 0.35),
            ),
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
                                  _formatTime(task.dateTime),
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