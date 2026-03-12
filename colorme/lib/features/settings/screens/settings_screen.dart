import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../app.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _apiUrlController;

  @override
  void initState() {
    super.initState();
    _apiUrlController = TextEditingController();
  }

  @override
  void dispose() {
    _apiUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsProvider);
    final themeMode = ref.watch(themeModeProvider);

    // Update controller if API URL changed
    if (_apiUrlController.text != state.apiUrl) {
      _apiUrlController.text = state.apiUrl;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // API Settings Section
          _SectionHeader(title: 'API Settings'),
          _SettingsTile(
            icon: Icons.cloud,
            title: 'Server URL',
            subtitle: state.apiUrl,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.isCheckingApi)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: state.isApiConnected ? AppColors.success : AppColors.error,
                    ),
                  ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right),
              ],
            ),
            onTap: () => _showApiUrlDialog(context, state),
          ),
          _SettingsTile(
            icon: Icons.refresh,
            title: 'Test Connection',
            subtitle: state.isApiConnected ? 'Connected' : 'Not connected',
            onTap: () => ref.read(settingsProvider.notifier).checkApiConnection(),
          ),

          const Divider(),

          // Default Settings Section
          _SectionHeader(title: 'Default Settings'),
          _SettingsTile(
            icon: Icons.image,
            title: 'Output Size',
            subtitle: '${state.outputSize}px',
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showOutputSizeDialog(context, state),
          ),
          _SettingsTile(
            icon: Icons.tune,
            title: 'Line Complexity',
            subtitle: '${state.complexity}%',
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showComplexityDialog(context, state),
          ),

          const Divider(),

          // Appearance Section
          _SectionHeader(title: 'Appearance'),
          _SettingsTile(
            icon: Icons.dark_mode,
            title: 'Theme',
            subtitle: _getThemeName(themeMode),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showThemeDialog(context, themeMode),
          ),

          const Divider(),

          // About Section
          _SectionHeader(title: 'About'),
          _SettingsTile(
            icon: Icons.info_outline,
            title: 'Version',
            subtitle: AppConstants.appVersion,
          ),

          const SizedBox(height: 32),

          // App Info
          Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.palette,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'AI-Powered Coloring Book Maker',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _getThemeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  void _showApiUrlDialog(BuildContext context, SettingsState state) {
    _apiUrlController.text = state.apiUrl;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Server URL'),
        content: TextField(
          controller: _apiUrlController,
          decoration: const InputDecoration(
            labelText: 'URL',
            hintText: 'http://localhost:8000',
          ),
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(settingsProvider.notifier).setApiUrl(_apiUrlController.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showOutputSizeDialog(BuildContext context, SettingsState state) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Output Size'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RadioOption(
              title: '256px',
              subtitle: 'Small, fast',
              value: 256,
              groupValue: state.outputSize,
              onChanged: (value) {
                ref.read(settingsProvider.notifier).setOutputSize(value!);
                Navigator.pop(context);
              },
            ),
            _RadioOption(
              title: '512px',
              subtitle: 'Medium, balanced',
              value: 512,
              groupValue: state.outputSize,
              onChanged: (value) {
                ref.read(settingsProvider.notifier).setOutputSize(value!);
                Navigator.pop(context);
              },
            ),
            _RadioOption(
              title: '768px',
              subtitle: 'Large, detailed',
              value: 768,
              groupValue: state.outputSize,
              onChanged: (value) {
                ref.read(settingsProvider.notifier).setOutputSize(value!);
                Navigator.pop(context);
              },
            ),
            _RadioOption(
              title: '1024px',
              subtitle: 'Maximum quality',
              value: 1024,
              groupValue: state.outputSize,
              onChanged: (value) {
                ref.read(settingsProvider.notifier).setOutputSize(value!);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showComplexityDialog(BuildContext context, SettingsState state) {
    int tempComplexity = state.complexity;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Line Complexity'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Slider(
                value: tempComplexity.toDouble(),
                min: 1,
                max: 100,
                divisions: 99,
                label: '$tempComplexity%',
                onChanged: (value) {
                  setState(() => tempComplexity = value.toInt());
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Simple'),
                  Text('$tempComplexity%'),
                  const Text('Detailed'),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                ref.read(settingsProvider.notifier).setComplexity(tempComplexity);
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showThemeDialog(BuildContext context, ThemeMode currentMode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RadioOption(
              title: 'System',
              subtitle: 'Follow device settings',
              value: ThemeMode.system,
              groupValue: currentMode,
              onChanged: (value) {
                ref.read(themeModeProvider.notifier).state = value!;
                Navigator.pop(context);
              },
            ),
            _RadioOption(
              title: 'Light',
              subtitle: 'Always light theme',
              value: ThemeMode.light,
              groupValue: currentMode,
              onChanged: (value) {
                ref.read(themeModeProvider.notifier).state = value!;
                Navigator.pop(context);
              },
            ),
            _RadioOption(
              title: 'Dark',
              subtitle: 'Always dark theme',
              value: ThemeMode.dark,
              groupValue: currentMode,
              onChanged: (value) {
                ref.read(themeModeProvider.notifier).state = value!;
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class _RadioOption<T> extends StatelessWidget {
  final String title;
  final String subtitle;
  final T value;
  final T groupValue;
  final ValueChanged<T?> onChanged;

  const _RadioOption({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;

    return ListTile(
      leading: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 6 : 2,
          ),
        ),
      ),
      title: Text(title),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      onTap: () => onChanged(value),
    );
  }
}
