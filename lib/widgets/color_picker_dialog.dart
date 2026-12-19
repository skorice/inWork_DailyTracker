
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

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
      builder: (_) => ColorPickerDialog(initialColor: initialColor),
    );
  }

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late HSVColor _selectedColor;
  late TextEditingController _hexController;

  bool _updatingHex = false;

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
      _updatingHex = true;
      _hexController.text = _toHex(color.toColor());
      _updatingHex = false;
    });
  }

  void _updateHex(String value) {
    if (_updatingHex) return;

    var hex = value.trim().replaceAll('#', '');

    if (hex.length == 6) {
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) {
        setState(() {
          _selectedColor = HSVColor.fromColor(Color(0xFF000000 | parsed));
        });
      }
    }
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
                    _updateColor(_selectedColor.withHue(value));
                  },
                ),
              ),

              const SizedBox(height: 12),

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
