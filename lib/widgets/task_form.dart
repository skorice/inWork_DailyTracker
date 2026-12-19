import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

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
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _repeatIntervalController =
      TextEditingController(text: '2');

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  bool _notificationEnabled = false;
  DateTime? _reminderAt;

  String _selectedOwner = 'Оба';
  Color _selectedColor = AppTheme.defaultTaskColor;
  bool _isImportant = false;
  String? _validationMessage;

  TaskRepeatType _selectedRepeatType = TaskRepeatType.none;

  @override
  void initState() {
    super.initState();

    final task = widget.initialTask;
    if (task == null) return;

    _titleController.text = task.title;
    _descriptionController.text = task.description;
    _repeatIntervalController.text = task.repeatInterval.toString();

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

  DateTime get _taskDateTime {
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
  }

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

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  Future<void> _openColorPicker() async {
    final color = await ColorPickerDialog.show(
      context,
      initialColor: _selectedColor,
    );

    if (!mounted || color == null) return;

    setState(() {
      _selectedColor = color;
    });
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
              Text(
                'По умолчанию за 15 минут до задачи',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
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

            // Интервал повторения.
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

            // Выбор цвета задачи.
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Цвет задачи',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),

            const SizedBox(height: 12),

            InkWell(
              onTap: _openColorPicker,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Theme.of(context).dividerColor,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _selectedColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Theme.of(context).colorScheme.outline),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Выбрать цвет',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _colorToHex(_selectedColor),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.palette_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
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

// ============================================================
// Окно выбора произвольного цвета
// ============================================================

class ColorPickerDialog extends StatefulWidget {
  const ColorPickerDialog({
    super.key,
    required this.initialColor,
  });

  final Color initialColor;

  static Future<Color?> show(
    BuildContext context, {
    required Color initialColor,
  }) {
    return showDialog<Color>(
      context: context,
      builder: (_) => ColorPickerDialog(
        initialColor: initialColor,
      ),
    );
  }

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late HSVColor _selectedColor;
  late TextEditingController _hexController;

  @override
  void initState() {
    super.initState();

    _selectedColor = HSVColor.fromColor(widget.initialColor);

    _hexController = TextEditingController(
      text: _toHex(widget.initialColor),
    );
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _color => _selectedColor.toColor();

  String _toHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  void _updateColor(HSVColor color) {
    setState(() {
      _selectedColor = color;
      _hexController.text = _toHex(color.toColor());
    });
  }

  void _updateHex(String value) {
    final hex = value.trim().replaceAll('#', '');

    if (hex.length != 6) return;

    final parsed = int.tryParse(hex, radix: 16);

    if (parsed == null) return;

    setState(() {
      _selectedColor = HSVColor.fromColor(
        Color(0xFF000000 | parsed),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final hueColor = HSVColor.fromAHSV(
      1,
      _selectedColor.hue,
      1,
      1,
    ).toColor();

    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      title: const Text('Выбор цвета'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Предварительный просмотр.
              Container(
                height: 70,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _color,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).colorScheme.outline),
                ),
              ),

              const SizedBox(height: 22),

              // Оттенок.
              const Text('Оттенок'),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 14,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 9,
                  ),
                ),
                child: Slider(
                  min: 0,
                  max: 360,
                  value: _selectedColor.hue,
                  activeColor: hueColor,
                  inactiveColor: Theme.of(context).dividerColor,
                  onChanged: (value) {
                    _updateColor(
                      _selectedColor.withHue(value),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              // Насыщенность.
              const Text('Насыщенность'),
              Slider(
                min: 0,
                max: 1,
                value: _selectedColor.saturation,
                activeColor: hueColor,
                onChanged: (value) {
                  _updateColor(
                    _selectedColor.withSaturation(value),
                  );
                },
              ),

              const SizedBox(height: 8),

              // Яркость.
              const Text('Яркость'),
              Slider(
                min: 0,
                max: 1,
                value: _selectedColor.value,
                activeColor: hueColor,
                onChanged: (value) {
                  _updateColor(
                    _selectedColor.withValue(value),
                  );
                },
              ),

              const SizedBox(height: 14),

              // HEX-код.
              const Text('HEX-код'),
              const SizedBox(height: 8),

              TextField(
                controller: _hexController,
                maxLength: 7,
                decoration: const InputDecoration(
                  counterText: '',
                  hintText: '#B8ACFF',
                  prefixIcon: Icon(Icons.tag),
                  border: OutlineInputBorder(),
                ),
                onChanged: _updateHex,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _color),
          child: const Text('Выбрать'),
        ),
      ],
    );
  }
}