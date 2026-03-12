import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../providers/convert_provider.dart';

class ConvertScreen extends ConsumerStatefulWidget {
  final String? imagePath;
  final ConvertMode initialMode;

  const ConvertScreen({
    super.key,
    this.imagePath,
    this.initialMode = ConvertMode.lineart,
  });

  @override
  ConsumerState<ConvertScreen> createState() => _ConvertScreenState();
}

class _ConvertScreenState extends ConsumerState<ConvertScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(convertProvider.notifier);
      notifier.reset();
      notifier.setMode(widget.initialMode);

      if (widget.imagePath != null) {
        notifier.setImageFile(File(widget.imagePath!));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(convertProvider);
    final styles = ref.watch(stylesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Coloring Page'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            ref.read(convertProvider.notifier).reset();
            context.pop();
          },
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Preview
                if (state.imageFile != null)
                  AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: state.result != null
                            ? _BeforeAfterView(
                                originalPath: state.imageFile!.path,
                                convertedPath: state.result!.convertedPath,
                              )
                            : Image.file(
                                state.imageFile!,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                  ),

                // Mode Selector
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ModeSelector(
                    selectedMode: state.mode,
                    onModeChanged: (mode) {
                      ref.read(convertProvider.notifier).setMode(mode);
                    },
                  ),
                ),

                const SizedBox(height: 24),

                // Style Selector (only for lineart mode)
                if (state.mode == ConvertMode.lineart) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Style',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  styles.when(
                    data: (styleList) => StyleSelector(
                      styles: styleList,
                      selectedStyleId: state.selectedStyle,
                      onStyleSelected: (style) {
                        ref.read(convertProvider.notifier).setStyle(style.id);
                      },
                    ),
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (error, stackTrace) => StyleSelector(
                      styles: StyleModel.defaults,
                      selectedStyleId: state.selectedStyle,
                      onStyleSelected: (style) {
                        ref.read(convertProvider.notifier).setStyle(style.id);
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Complexity Slider
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Line Complexity',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${state.complexity}%',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: state.complexity.toDouble(),
                          min: 1,
                          max: 100,
                          divisions: 99,
                          onChanged: (value) {
                            ref.read(convertProvider.notifier).setComplexity(value.toInt());
                          },
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Simple', style: Theme.of(context).textTheme.bodySmall),
                            Text('Detailed', style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Options
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Options',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _OptionTile(
                          title: 'Invert Colors',
                          subtitle: 'White lines on black background',
                          value: state.invert,
                          onChanged: (value) {
                            ref.read(convertProvider.notifier).setInvert(value);
                          },
                        ),
                        _OptionTile(
                          title: 'Use AI Enhancement',
                          subtitle: 'Better quality, slower processing',
                          value: state.useAi,
                          onChanged: (value) {
                            ref.read(convertProvider.notifier).setUseAi(value);
                          },
                        ),
                      ],
                    ),
                  ),
                ],

                // Error Message
                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: AppColors.error),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              state.error!,
                              style: const TextStyle(color: AppColors.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Loading Overlay
          if (state.isConverting)
            const LoadingOverlay(
              message: 'Creating your coloring page...',
            ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: state.result != null
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          ref.read(convertProvider.notifier).reset();
                          ref.read(convertProvider.notifier).setImageFile(state.imageFile!);
                        },
                        child: const Text('Try Again'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final creation = state.result!;
                          ref.read(convertProvider.notifier).reset();
                          if (creation.type == CreationType.colorByNumber) {
                            context.go('${AppRoutes.colorByNumber}/${creation.id}');
                          } else {
                            context.go('${AppRoutes.coloring}/${creation.id}');
                          }
                        },
                        child: const Text('Start Coloring'),
                      ),
                    ),
                  ],
                )
              : SizedBox(
                  width: double.infinity,
                  child: LoadingButton(
                    isLoading: state.isConverting,
                    label: state.mode == ConvertMode.lineart ? 'Convert to Line Art' : 'Generate Color by Number',
                    icon: Icons.auto_fix_high,
                    onPressed: state.imageFile != null
                        ? () => ref.read(convertProvider.notifier).convert()
                        : null,
                  ),
                ),
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final ConvertMode selectedMode;
  final ValueChanged<ConvertMode> onModeChanged;

  const _ModeSelector({
    required this.selectedMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              icon: Icons.auto_fix_high,
              label: 'Line Art',
              isSelected: selectedMode == ConvertMode.lineart,
              onTap: () => onModeChanged(ConvertMode.lineart),
            ),
          ),
          Expanded(
            child: _ModeButton(
              icon: Icons.format_paint,
              label: 'Color by Number',
              isSelected: selectedMode == ConvertMode.colorByNumber,
              onTap: () => onModeChanged(ConvertMode.colorByNumber),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _OptionTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: SwitchListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _BeforeAfterView extends StatefulWidget {
  final String originalPath;
  final String convertedPath;

  const _BeforeAfterView({
    required this.originalPath,
    required this.convertedPath,
  });

  @override
  State<_BeforeAfterView> createState() => _BeforeAfterViewState();
}

class _BeforeAfterViewState extends State<_BeforeAfterView> {
  bool _showOriginal = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _showOriginal = true),
      onTapUp: (_) => setState(() => _showOriginal = false),
      onTapCancel: () => setState(() => _showOriginal = false),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(_showOriginal ? widget.originalPath : widget.convertedPath),
            fit: BoxFit.cover,
          ),
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _showOriginal ? 'Original' : 'Tap & hold to see original',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
