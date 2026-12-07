import 'package:flutter/material.dart';
import 'shopping_screen.dart';
import 'movies_screen.dart';
import 'recepies_screen.dart';
import 'series_screen.dart';
import '../widgets/task_form.dart';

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
enum TaskRepeatType {
  none,
  daily,
  weekly,
  everyNdays,
  monthly,
  everyNweeks,
  everyNhours
}
// Модель одной демонстрационной задачи.
// Пока данные хранятся непосредственно в коде.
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

  // 0 - понедельник, 1 - вторник и так далее.
  final DateTime dateTime;
  final String title;
  final String owner;
  final String description;
  final Color color;
  final bool isImportant;

  final bool notificationEnabled;
  final DateTime? reminderAt;
  final TaskRepeatType repeatType;
  final int repeatInterval;
}

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  // Разделы, которые будут доступны в верхнем меню.
  static const List<String> _sections = [
    'План',
    'Рецепты',
    'Фильмы',
    'Сериалы',
    'Месяц',
    'Закупка'
  ];

  // Демонстрационные задачи для проверки интерфейса.
  // Позже заменим их реальными данными из Supabase.
  List<PlannerTask> get _demoTasks => [
    PlannerTask(
      dateTime: _dateForDay(0, 9, 30),
      title: 'Спланировать неделю',
      owner: 'Оба',
      color: Color(0xFFB8ACFF),
      isImportant: true,
    ),
    PlannerTask(
      dateTime: _dateForDay(0, 18, 0),
      title: 'Купить продукты',
      owner: 'Кора',
      color: Color(0xFF78DCCB),
    ),
    PlannerTask(
      dateTime: _dateForDay(1, 17, 30),
      title: 'Поработать над проектом',
      owner: 'Юкич',
      color: Color(0xFF83B8FF),
      isImportant: true,
    ),
    PlannerTask(
      dateTime: _dateForDay(2, 19, 0),
      title: 'Приготовить ужин',
      owner: 'Оба',
      color: Color(0xFFFFC078),
    ),
    PlannerTask(
      dateTime: _dateForDay(3, 10, 0),
      title: 'Разобрать дела',
      owner: 'Кора',
      color: Color(0xFFFF91B5),
    ),
    PlannerTask(
      dateTime: _dateForDay(3, 19, 30),
      title: 'Прогулка',
      owner: 'Оба',
      color: Color(0xFF78DCCB),
    ),
    PlannerTask(
      dateTime: _dateForDay(4, 20, 0),
      title: 'Вечер кино',
      owner: 'Оба',
      color: Color(0xFFB8ACFF),
    ),
    PlannerTask(
      dateTime: _dateForDay(5, 12, 0),
      title: 'Уборка дома',
      owner: 'Оба',
      color: Color(0xFF83B8FF),
    ),
    PlannerTask(
      dateTime: _dateForDay(6, 17, 0),
      title: 'Подготовить следующую неделю',
      owner: 'Юкич',
      color: Color(0xFFFFC078),
    ),
  ];

  // Какой раздел сейчас открыт.
  String _activeSection = 'План';

  // Какое представление выбрано на узком экране.
  PlannerMobileView _mobileView = PlannerMobileView.today;

  // Сегодняшняя дата без информации о часах и минутах.2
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
  DateTime _dateForDay(
    int dayOffset,
    int hour,
    int minute, 
  ){
    final date = _weekStart.add(Duration(days: dayOffset));

    return DateTime(
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    );
  }

  // Возвращаем задачи для конкретного дня недели.
List<PlannerTask> _tasksForDay(DateTime date) {
  return _demoTasks.where((task) {
    return task.dateTime.year == date.year &&
        task.dateTime.month == date.month &&
        task.dateTime.day == date.day;
  }).toList();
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
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) {
                    return const TaskForm();
                  },
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Создать задачу'),
            )
          : null,
    );
  }

  // Выбираем страницу для отображения.
  Widget _buildActiveSection(bool isCompact) {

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
                  size: 18,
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
              ),
            ),
          ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF191A22),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFFB8ACFF),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Сейчас здесь демонстрационные задачи. '
                  'Позже добавим создание, редактирование '
                  'и сохранение задач.',
                  style: TextStyle(
                    color: Color(0xFFBDBDCA),
                    height: 1.5,
                  ),
                ),
              ),
            ],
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
  });

  final DateTime date;
  final List<PlannerTask> tasks;
  final bool isToday;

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
                        size: 7,
                        color: Color(0xFFB8ACFF),
                      ),
                  ],
                ),

                const SizedBox(height: 4),

                Text(
                  '${date.day} ${_shortMonths[date.month - 1]}',
                  style: const TextStyle(
                    fontSize: 12,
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
  });

  final DateTime date;
  final List<PlannerTask> tasks;
  final bool isToday;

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
  });

  final PlannerTask task;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 7 : 12),
      decoration: BoxDecoration(
        color: task.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: task.color.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: compact ? 42 : 48,
            decoration: BoxDecoration(
              color: task.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          SizedBox(width: compact ? 6 : 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _formatTime(task.dateTime),
                        style: TextStyle(
                          color: task.color,
                          fontSize: compact ? 10 : 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    if (task.isImportant)
                      Icon(
                        Icons.star_rounded,
                        size: compact ? 13 : 16,
                        color: task.color,
                      ),
                  ],
                ),

                const SizedBox(height: 5),

                Text(
                  task.title,
                  maxLines: compact ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11 : 14,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),

                if (!compact) ...[
                  const SizedBox(height: 9),

                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 15,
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
        ],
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