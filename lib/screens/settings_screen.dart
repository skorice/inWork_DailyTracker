
import 'package:flutter/material.dart';

import '../services/startup_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';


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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppTheme.accent,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).dividerColor,
        ),
      ),
      child: child,
    );
  }

  Widget _buildThemeSettings() {
    return AnimatedBuilder(
      animation: themeController,
      builder: (context, child) {
        final isDark = themeController.isDark;

        return _buildSettingsCard(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: AppTheme.accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Оформление приложения',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            isDark ? 'Тёмная тема' : 'Светлая тема',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: isDark,
                      onChanged: (value) {
                        themeController.setDark(value);
                      },
                      activeTrackColor: AppTheme.accent,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _themePreview(
                        title: 'Светлая',
                        selected: !isDark,
                        background: AppTheme.lightBackground,
                        surface: AppTheme.lightSurface,
                        textColor: AppTheme.lightText,
                        onTap: () => themeController.setDark(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _themePreview(
                        title: 'Тёмная',
                        selected: isDark,
                        background: AppTheme.darkBackground,
                        surface: AppTheme.darkSurface,
                        textColor: AppTheme.darkText,
                        onTap: () => themeController.setDark(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _themePreview({
    required String title,
    required bool selected,
    required Color background,
    required Color surface,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? AppTheme.accent : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 42,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: AppTheme.accent,
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              title,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartupSettings() {
    final supported = StartupService.isSupported;

    return _buildSettingsCard(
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
                color: AppTheme.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.power_settings_new_rounded,
                color: AppTheme.accent,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Запускать вместе с Windows',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'DailyTracker будет автоматически открываться '
                    'при входе в Windows.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                color: AppTheme.grey,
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
                activeTrackColor: AppTheme.accent,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final supported = StartupService.isSupported;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildSectionTitle('Внешний вид'),
              _buildThemeSettings(),
              const SizedBox(height: 28),

              _buildSectionTitle('Общие'),
              _buildStartupSettings(),

              if (!supported) ...[
                const SizedBox(height: 12),
                Text(
                  'Автозапуск доступен только в приложении для Windows.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppTheme.danger,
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
