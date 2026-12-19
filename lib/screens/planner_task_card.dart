part of 'planner_screen.dart';

// Универсальная карточка задачи для календарей.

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
                                    ? PlannerStyles.textSecondary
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
                                  Icon(
                                    Icons.person_outline_rounded,
                                    size: 18,
                                    color: PlannerStyles.textSecondary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    task.owner,
                                    style:  TextStyle(
                                      fontSize: 12,
                                      color: PlannerStyles.textSecondary,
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
                          ? PlannerStyles.success
                          : PlannerStyles.textSecondary,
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
            style:  TextStyle(
              color: PlannerStyles.text,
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
