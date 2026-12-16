import 'package:flutter/material.dart';

import '../services/startup_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isStartupEnabled = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStartupState();
  }

  Future<void> _loadStartupState() async {
    if (!StartupService.isSupported) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final enabled = await StartupService.isEnabled();
      if (!mounted) return;

      setState(() {
        _isStartupEnabled = enabled;
        _isLoading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Не удалось проверить автозапуск: $error';
      });
    }
  }

  Future<void> _changeStartup(bool enabled) async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await StartupService.setEnabled(enabled);
      if (!mounted) return;

      setState(() {
        _isStartupEnabled = enabled;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'DailyTracker будет запускаться вместе с Windows'
                : 'Автозапуск DailyTracker отключён',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Не удалось изменить автозапуск: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final supported = StartupService.isSupported;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
        backgroundColor: const Color(0xFF101116),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Общие',
                style: TextStyle(
                  color: Color(0xFFB8ACFF),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF191A22),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF2D2E39)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFB8ACFF).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.power_settings_new_rounded,
                          color: Color(0xFFB8ACFF),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Запускать вместе с Windows',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'DailyTracker будет автоматически открываться '
                              'при входе в Windows.',
                              style: TextStyle(
                                color: Color(0xFF9B9BAA),
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (!supported)
                        const Icon(
                          Icons.desktop_windows_outlined,
                          color: Color(0xFF777987),
                        )
                      else if (_isLoading || _isSaving)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Switch.adaptive(
                          value: _isStartupEnabled,
                          onChanged: _changeStartup,
                          activeTrackColor: const Color(0xFF9B8CFF),
                        ),
                    ],
                  ),
                ),
              ),
              if (!supported) ...[
                const SizedBox(height: 12),
                const Text(
                  'Эта настройка доступна только в приложении для Windows.',
                  style: TextStyle(
                    color: Color(0xFF9B9BAA),
                    fontSize: 12,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12,
                  ),
                ),
                if (supported)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _loadStartupState,
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Повторить'),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
