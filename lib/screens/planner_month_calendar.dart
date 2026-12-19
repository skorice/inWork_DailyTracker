part of 'planner_screen.dart';

// Месячный календарь с распределением задач по исполнителям.
extension _PlannerMonthCalendar on _PlannerScreenState {
  Widget _buildMonthCalendar() {
    final month = _monthCursor;
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingDays = firstDay.weekday - 1;
    final totalCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16, top: 4),
          child: Row(
            children: [
              _monthNavigationButton(
                tooltip: 'Предыдущий месяц',
                icon: Icons.chevron_left_rounded,
                onPressed: () => _changeMonth(-1),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${_months[_monthCursor.month - 1][0].toUpperCase()}${_months[_monthCursor.month - 1].substring(1)} ${_monthCursor.year}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        letterSpacing: 0.3,
                        fontWeight: FontWeight.w800,
                        color: PlannerStyles.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                     Text(
                      'ЗАГРУЗКА ПО ДНЯМ',
                      style: TextStyle(
                        color: PlannerStyles.textSecondary,
                        fontSize: 10,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _monthNavigationButton(
                tooltip: 'Следующий месяц',
                icon: Icons.chevron_right_rounded,
                onPressed: () => _changeMonth(1),
              ),
              const SizedBox(width: 4),
              _monthNavigationButton(
                tooltip: 'Текущий месяц',
                icon: Icons.today_rounded,
                onPressed: _goToCurrentMonth,
                emphasized: true,
              ),
            ],
          ),
        ),
        Row(
          children: List.generate(7, (index) {
            return Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    _shortWeekdays[index].toUpperCase(),
                    style: TextStyle(
                      color: PlannerStyles.textMuted,
                      fontSize: 13,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 900;
              final spacing = isDesktop ? 9.0 : 6.0;
              final cellWidth = (constraints.maxWidth - spacing * 6) / 7;
              final rowCount = totalCells ~/ 7;
              final cellHeight = (constraints.maxHeight - spacing * (rowCount - 1)) / rowCount;
              final ratio = cellWidth / cellHeight;

              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 8, top: 1),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  childAspectRatio: ratio.isFinite && ratio > 0 ? ratio : 0.8,
                ),
                itemCount: totalCells,
                itemBuilder: (context, index) {
                  final dayNumber = index - leadingDays + 1;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return const SizedBox.shrink();
                  }

                  final date = DateTime(month.year, month.month, dayNumber);
                  final dayTasks = TaskRecurrence.occurrencesForDay(_tasks, date)
                      .where((task) => _visibleOwners.contains(task.owner))
                      .toList();
                  final koraCount = dayTasks.where((task) => task.owner == 'Кора').length;
                  final yukichCount = dayTasks.where((task) => task.owner == 'Юкич').length;
                  final commonCount = dayTasks.where((task) => task.owner == 'Оба').length;
                  final count = dayTasks.length;
                  final isToday = _isToday(date);

                  final intensity = count == 0
                      ? 0.12
                      : (0.25 + count * 0.075).clamp(0.25, 1.0).toDouble();
                  final accent = Color.lerp(
                    PlannerStyles.text,
                    PlannerStyles.accent,
                    intensity,
                  )!;

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(isDesktop ? 15 : 10),
                      onTap: () => _selectMonthDate(date),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop ? 8 : 2,
                          vertical: isDesktop ? 9 : 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isToday
                                ? const [AppTheme.darkSurfaceAlt, AppTheme.darkBackground]
                                : [
                                    Color.lerp(PlannerStyles.surfaceAlt, PlannerStyles.surfaceMuted, intensity * 0.35)!,
                                    PlannerStyles.surface,
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(isDesktop ? 15 : 10),
                          border: Border.all(
                            color: isToday ? PlannerStyles.accent : accent,
                            width: isToday ? 2.4 : (count == 0 ? 1 : 1.1 + intensity * 1.5),
                          ),
                          boxShadow: [
                            if (count > 0 || isToday)
                              BoxShadow(
                                color: (isToday ? PlannerStyles.accent : accent)
                                    .withValues(alpha: isDesktop ? 0.10 + intensity * 0.08 : 0.04),
                                blurRadius: isDesktop ? 12 : 5,
                                spreadRadius: 0,
                              ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: TextStyle(
                                color: PlannerStyles.text,
                                fontSize: isDesktop ? 25 : 16,
                                height: 1.0,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: isDesktop ? 11 : 5),
                            if (isDesktop) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: _monthOwnerCountLine(
                                      'Кора', koraCount, AppTheme.ownerKora, 12,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: _monthOwnerCountLine(
                                      'Юкич', yukichCount, AppTheme.ownerYukich, 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              _monthOwnerCountLine(
                                'Общие', commonCount, AppTheme.ownerCommon, 12,
                              ),
                            ] else ...[
                              _monthMobileOwnerCountLine(
                                'Кора', koraCount, AppTheme.ownerKora,
                              ),
                              const SizedBox(height: 3),
                              _monthMobileOwnerCountLine(
                                'Юкич', yukichCount, AppTheme.ownerYukich,
                              ),
                              const SizedBox(height: 3),
                              _monthMobileOwnerCountLine(
                                'Общие', commonCount, AppTheme.ownerCommon,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _monthNavigationButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
    bool emphasized = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: emphasized ? PlannerStyles.accent.withValues(alpha: 0.16) : PlannerStyles.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              size: 22,
              color: emphasized ? PlannerStyles.accent : PlannerStyles.textMuted,
            ),
          ),
        ),
      ),
    );
  }


  Widget _monthMobileOwnerCountLine(
    String label,
    int count,
    Color color,
  ) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: _monthOwnerCountLine(label, count, color, 9.5),
    );
  }

  Widget _monthOwnerCountLine(String label, int count, Color color, double fontSize) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: fontSize < 9 ? 4 : 6,
          height: fontSize < 9 ? 4 : 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label: $count',
          style: TextStyle(
            color: count == 0 ? PlannerStyles.textMuted : color,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
