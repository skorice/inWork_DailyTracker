part of 'planner_screen.dart';

// Виджеты календаря для недельного представления.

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
