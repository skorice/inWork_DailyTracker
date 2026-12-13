import 'package:flutter/material.dart';

import '../models/task_repeat_type.dart';
import '../models/planner_task.dart';
import '../services/task_recurrence.dart';

class TaskForm extends StatefulWidget {
  const TaskForm({super.key, this.initialTask});

  final PlannerTask? initialTask;

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  // Контроллеры текстовых полей.
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _repeatIntervalController =
      TextEditingController(text: '2');

  // Дата и время самой задачи.
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  // Настройки напоминания.
  bool _notificationEnabled = false;
  DateTime? _reminderAt;

  // Исполнитель, цвет и важность.
  String _selectedOwner = 'Оба';
  Color _selectedColor = const Color(0xFFB8ACFF);
  bool _isImportant = false;
  String? _validationMessage;

  // Настройки повторения.
  TaskRepeatType _selectedRepeatType = TaskRepeatType.none;

  @override
  void initState() {
    super.initState();

    final task = widget.initialTask;
    if (task == null) return;

    _titleController.text = task.title;
    _descriptionController.text = task.description;
    _repeatIntervalController.text = task.repeatInterval.toString();

    // При редактировании повторяющейся задачи используем дату
    // конкретного экземпляра, открытого в календаре.
    final initialDateTime = task.scheduledDateTime;

    _selectedDate = DateTime(
      initialDateTime.year,
      initialDateTime.month,
      initialDateTime.day,
    );
    _selectedTime = TimeOfDay.fromDateTime(initialDateTime);

    _notificationEnabled = task.notificationEnabled;
    _reminderAt = task.scheduledReminderAt;
    _selectedOwner = task.owner;
    _selectedColor = task.color;
    _isImportant = task.isImportant;
    _selectedRepeatType = task.repeatType;
  }

  // Расширенная палитра: 40 цветов.
  static const List<Color> _availableColors = [
    // Фиолетовые
    Color(0xFFB8ACFF),
    Color(0xFF9B8CFF),
    Color(0xFF8068E8),
    Color(0xFF6847C7),
    Color(0xFFD6B4FF),

    // Розовые
    Color(0xFFFF91B5),
    Color(0xFFFF6F9F),
    Color(0xFFE85D8F),
    Color(0xFFFFB6C8),
    Color(0xFFD98ACB),

    // Красные
    Color(0xFFFF8A80),
    Color(0xFFE85D5D),
    Color(0xFFCC4545),
    Color(0xFFFFB0A8),
    Color(0xFFB85C70),

    // Оранжевые
    Color(0xFFFFC078),
    Color(0xFFFFA45B),
    Color(0xFFE88743),
    Color(0xFFFFD19A),
    Color(0xFFC87945),

    // Жёлтые
    Color(0xFFFFE082),
    Color(0xFFF4D35E),
    Color(0xFFD6BD48),
    Color(0xFFFFE9A8),
    Color(0xFFB8A64D),

    // Зелёные
    Color(0xFF78DCCB),
    Color(0xFF42BFA8),
    Color(0xFF4CAF80),
    Color(0xFF83C96B),
    Color(0xFFB4D986),

    // Голубые и синие
    Color(0xFF83B8FF),
    Color(0xFF5598F0),
    Color(0xFF3975CC),
    Color(0xFF73D4E8),
    Color(0xFF4AA6B8),

    // Нейтральные
    Color(0xFFB0BEC5),
    Color(0xFF90A4AE),
    Color(0xFF9E9E9E),
    Color(0xFFBCAAA4),
    Color(0xFF8D8296),
  ];

  // Объединяем выбранную дату и время задачи.
  DateTime get _taskDateTime {
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
  }

  // Если пользователь не выбрал напоминание вручную,
  // предлагаем время за 15 минут до задачи.
  DateTime get _effectiveReminderAt {
    return _reminderAt ??
        _taskDateTime.subtract(const Duration(minutes: 15));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _repeatIntervalController.dispose();
    super.dispose();
  }

  // Меняем дату или время задачи и сдвигаем напоминание
  // на такую же величину, чтобы оно осталось привязано к задаче.
  void _updateTaskDateTime(DateTime newDateTime) {
    final previousDateTime = _taskDateTime;

    setState(() {
      if (_reminderAt != null) {
        _reminderAt = TaskRecurrence.shiftDateTime(
          base: _reminderAt!,
          from: previousDateTime,
          to: newDateTime,
          repeatType: _selectedRepeatType,
        );
      }

      _selectedDate = DateTime(
        newDateTime.year,
        newDateTime.month,
        newDateTime.day,
      );
      _selectedTime = TimeOfDay.fromDateTime(newDateTime);
    });
  }

  // Выбор даты задачи.
  Future<void> _selectDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (!mounted || pickedDate == null) return;

    _updateTaskDateTime(
      DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      ),
    );
  }

  // Выбор времени задачи в 24-часовом формате.
  Future<void> _selectTime() async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );

    if (!mounted || pickedTime == null) return;

    _updateTaskDateTime(
      DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      ),
    );
  }

  // Выбор даты напоминания.
  Future<void> _selectReminderDate() async {
    final currentReminder = _effectiveReminderAt;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: currentReminder,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (!mounted || pickedDate == null) return;

    setState(() {
      _reminderAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        currentReminder.hour,
        currentReminder.minute,
      );
    });
  }

  // Выбор времени напоминания в 24-часовом формате.
  Future<void> _selectReminderTime() async {
    final currentReminder = _effectiveReminderAt;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(currentReminder),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );

    if (!mounted || pickedTime == null) return;

    setState(() {
      _reminderAt = DateTime(
        currentReminder.year,
        currentReminder.month,
        currentReminder.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  // Форматирование даты для кнопок.
  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  // Форматирование времени для кнопок.
  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  void _saveTask() {
    final title = _titleController.text.trim();

    if (title.isEmpty) {
      setState(() {
        _validationMessage = 'Введите название задачи';
      });
      return;
    }

    final bool needsInterval =
        _selectedRepeatType == TaskRepeatType.everyNDays ||
        _selectedRepeatType == TaskRepeatType.everyNWeeks ||
        _selectedRepeatType == TaskRepeatType.everyNHours;

    final int repeatInterval = needsInterval
        ? int.tryParse(_repeatIntervalController.text.trim()) ?? 0
        : 1;

    if (needsInterval && repeatInterval <= 0) {
      setState(() {
        _validationMessage = 'Интервал должен быть больше нуля';
      });
      return;
    }

    if (_notificationEnabled &&
        !_effectiveReminderAt.isBefore(_taskDateTime)) {
      setState(() {
        _validationMessage = 'Напоминание должно быть раньше задачи';
      });
      return;
    }

    final newTask = PlannerTask(
      id: widget.initialTask?.id,
      isCompleted: widget.initialTask?.isCompleted ?? false,
      dateTime: _taskDateTime,
      title: title,
      description: _descriptionController.text.trim(),
      owner: _selectedOwner,
      color: _selectedColor,
      isImportant: _isImportant,
      notificationEnabled: _notificationEnabled,
      reminderAt: _notificationEnabled ? _effectiveReminderAt : null,
      repeatType: _selectedRepeatType,
      repeatInterval: repeatInterval,
      completedOccurrences:
          widget.initialTask?.completedOccurrences ?? const [],
      skippedOccurrences:
          widget.initialTask?.skippedOccurrences ?? const [],
      recurrenceEndDate: widget.initialTask?.recurrenceEndDate,
    );

    Navigator.of(context).pop(newTask);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initialTask == null ? 'Новая задача' : 'Редактировать задачу',
      ),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Название задачи.
            TextField(
              controller: _titleController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Название задачи',
                hintText: 'Например, купить продукты',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            // Описание задачи.
            TextField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Описание',
                hintText: 'Дополнительная информация',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 20),

            // Дата и время выполнения задачи.
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(_formatDate(_selectedDate)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectTime,
                    icon: const Icon(Icons.access_time),
                    label: Text(_formatTime(_selectedTime)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Переключатель напоминания.
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Напоминание'),
              subtitle: Text(
                _notificationEnabled
                    ? 'Напоминание включено'
                    : 'Без напоминания',
              ),
              value: _notificationEnabled,
              onChanged: (enabled) {
                setState(() {
                  _notificationEnabled = enabled;
                });
              },
            ),

            // Дата и время напоминания показываются,
            // только если переключатель включён.
            if (_notificationEnabled) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _selectReminderDate,
                      icon: const Icon(Icons.calendar_month),
                      label: Text(_formatDate(_effectiveReminderAt)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _selectReminderTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(
                        _formatTime(
                          TimeOfDay.fromDateTime(_effectiveReminderAt),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'По умолчанию за 15 минут до задачи',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF9B9BAA),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Повторение задачи.
            DropdownButtonFormField<TaskRepeatType>(
              initialValue: _selectedRepeatType,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Повторение',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: TaskRepeatType.none,
                  child: Text('Не повторять'),
                ),
                DropdownMenuItem(
                  value: TaskRepeatType.daily,
                  child: Text('Ежедневно'),
                ),
                DropdownMenuItem(
                  value: TaskRepeatType.everyNDays,
                  child: Text('Каждые N дней'),
                ),
                DropdownMenuItem(
                  value: TaskRepeatType.weekly,
                  child: Text('Каждую неделю'),
                ),
                DropdownMenuItem(
                  value: TaskRepeatType.everyNWeeks,
                  child: Text('Каждые N недель'),
                ),
                DropdownMenuItem(
                  value: TaskRepeatType.monthly,
                  child: Text('Ежемесячно'),
                ),
                DropdownMenuItem(
                  value: TaskRepeatType.everyNHours,
                  child: Text('Каждые N часов'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _selectedRepeatType = value;
                });
              },
            ),

            // Числовой интервал нужен только для вариантов с N.
            if (_selectedRepeatType == TaskRepeatType.everyNDays ||
                _selectedRepeatType == TaskRepeatType.everyNWeeks ||
                _selectedRepeatType == TaskRepeatType.everyNHours) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _repeatIntervalController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Интервал повторения',
                  hintText: 'Например, 3',
                  helperText: 'Количество дней, недель или часов',
                  border: OutlineInputBorder(),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Выбор исполнителя.
            DropdownButtonFormField<String>(
              initialValue: _selectedOwner,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Исполнитель',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Кора', child: Text('Кора')),
                DropdownMenuItem(value: 'Юкич', child: Text('Юкич')),
                DropdownMenuItem(value: 'Оба', child: Text('Оба')),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _selectedOwner = value;
                });
              },
            ),

            const SizedBox(height: 20),

            // Подпись палитры.
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Цвет задачи',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),

            const SizedBox(height: 12),

                       // Палитра цветов.
           
            // Палитра цветов.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF191A22),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF353641),
                ),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _availableColors.map((color) {
                  final isSelected = _selectedColor == color;

                  return Tooltip(
                    message:
                        '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedColor = color;
                        });
                      },
                      borderRadius: BorderRadius.circular(30),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? Colors.white
                                : Colors.transparent,
                            width: 3,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.45),
                                    blurRadius: 9,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                color: Color(0xFF181622),
                                size: 19,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),


            const SizedBox(height: 12),

            // Важность задачи.
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Важная задача'),
              value: _isImportant,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (value) {
                setState(() {
                  _isImportant = value ?? false;
                });
              },
            ),
            if (_validationMessage != null) ...[
              const SizedBox(height: 10),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _validationMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Закрыть'),
        ),

        FilledButton.icon(
          onPressed: _saveTask,
          icon: const Icon(Icons.add),
          label: Text(widget.initialTask == null ? 'Создать' : 'Сохранить'),
        ),
      ],
    );
  }
}
