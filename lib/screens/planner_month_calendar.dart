part of 'planner_screen.dart';

// Месячный календарь с количеством задач на каждый день.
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
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Предыдущий месяц',
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${_months[_monthCursor.month - 1][0].toUpperCase()}${_months[_monthCursor.month - 1].substring(1)} ${_monthCursor.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD6D6E0),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Следующий месяц',
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              IconButton(
                tooltip: 'Текущий месяц',
                onPressed: _goToCurrentMonth,
                icon: const Icon(Icons.today_rounded, size: 19),
              ),
            ],
          ),
        ),
        Row(
          children: List.generate(7, (index) {
            return Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _shortWeekdays[index],
                    style: const TextStyle(
                      color: Color(0xFF9293A2),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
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
              final spacing = 6.0;
              final cellWidth = (constraints.maxWidth - spacing * 6) / 7;
              final rowCount = totalCells ~/ 7;
              final cellHeight = (constraints.maxHeight - spacing * (rowCount - 1)) / rowCount;
              final ratio = cellWidth / cellHeight;

              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 8),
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
                  final tasks = _tasksForDay(date);
                  final count = tasks.length;
                  final isToday = _isToday(date);
                  final intensity = count == 0 ? 0.16 : (0.30 + count * 0.13).clamp(0.30, 1.0).toDouble();
                  final borderColor = Color.lerp(
                    const Color(0xFF454653),
                    const Color(0xFFB8ACFF),
                    intensity,
                  )!;

                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        _selectedTodayDate = date;
                        _selectedWeekStart = _startOfWeek(date);
                        _activeSection = 'План';
                        _mobileView = PlannerMobileView.today;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                      decoration: BoxDecoration(
                        color: isToday
                            ? const Color(0xFFB8ACFF).withValues(alpha: 0.12)
                            : const Color(0xFF191A22),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isToday ? const Color(0xFFB8ACFF) : borderColor,
                          width: isToday ? 2 : (count == 0 ? 1 : 1 + intensity * 1.3),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNumber',
                            style: TextStyle(
                              color: isToday ? const Color(0xFFB8ACFF) : const Color(0xFFE2E2EA),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _shortWeekdays[date.weekday - 1],
                            style: const TextStyle(
                              color: Color(0xFF9293A2),
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _monthTaskCountLabel(count),
                              maxLines: 1,
                              style: TextStyle(
                                color: count == 0 ? const Color(0xFF777887) : const Color(0xFFD6D0FF),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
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

  String _monthTaskCountLabel(int count) {
    if (count == 0) return 'Нет задач';
    final mod100 = count % 100;
    final mod10 = count % 10;
    final word = mod100 >= 11 && mod100 <= 14
        ? 'задач'
        : (mod10 == 1 ? 'задача' : (mod10 >= 2 && mod10 <= 4 ? 'задачи' : 'задач'));
    return '$count $word';
  }
}
