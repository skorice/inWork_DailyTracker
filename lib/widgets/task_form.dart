import 'package:flutter/material.dart';

class TaskForm extends StatefulWidget {
  const TaskForm({super.key});

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {

  final TextEditingController _titleController =
    TextEditingController();
  final TextEditingController _descriptionController =
    TextEditingController();
  DateTime _selectedDate = DateTime.now();

  TimeOfDay _selectedTime = TimeOfDay.now();

  // Исполнитель задачи.
String _selectedOwner = 'Оба';

// Цвет задачи по умолчанию.
Color _selectedColor = const Color(0xFFB8ACFF);

// Важность задачи.
bool _isImportant = false;

// Доступные цвета задач.
static const List<Color> _availableColors = [
  Color(0xFFB8ACFF),
  Color(0xFF78DCCB),
  Color(0xFF83B8FF),
  Color(0xFFFFC078),
  Color(0xFFFF91B5),
];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
  final DateTime? pickedDate = await showDatePicker(
    context: context,
    initialDate: _selectedDate,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

  if (pickedDate == null) return;

  setState(() {
    _selectedDate = pickedDate;
  });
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

    if (pickedTime == null) return;

    setState(() {
      _selectedTime = pickedTime;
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Новая задача'),

  content: SizedBox(
    width: 360,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Название задачи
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

        // Описание задачи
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

        // Выбор даты и времени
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
            DropdownMenuItem(
              value: 'Кора',
              child: Text('Кора'),
            ),
            DropdownMenuItem(
              value: 'Юкич',
              child: Text('Юкич'),
            ),
            DropdownMenuItem(
              value: 'Оба',
              child: Text('Оба'),
            ),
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
        Wrap(
          spacing: 14,
          runSpacing: 10,
          children: _availableColors.map((color) {
            final bool isSelected = _selectedColor == color;

            return InkWell(
              onTap: () {
                setState(() {
                  _selectedColor = color;
                });
              },
              borderRadius: BorderRadius.circular(30),
              child: Container(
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
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        color: Color(0xFF181622),
                        size: 19,
                      )
                    : null,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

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
      ],
    );
  }

}