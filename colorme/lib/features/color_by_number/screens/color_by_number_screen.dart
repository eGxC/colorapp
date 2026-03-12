import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/color_by_number_provider.dart';

class ColorByNumberScreen extends ConsumerWidget {
  final int creationId;

  const ColorByNumberScreen({super.key, required this.creationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(colorByNumberProvider(creationId));

    if (state.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.error != null || state.creation == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppColors.error),
              const SizedBox(height: 16),
              Text(state.error ?? 'Creation not found'),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Color by Number'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () async {
            await ref.read(colorByNumberProvider(creationId).notifier).saveProgress();
            if (context.mounted) context.pop();
          },
        ),
        actions: [
          if (state.isComplete)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () => _shareCreation(context, state),
            ),
          PopupMenuButton<String>(
            onSelected: (value) => _handleMenuAction(context, ref, value),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'save', child: Text('Save Progress')),
              const PopupMenuItem(value: 'share', child: Text('Share')),
              const PopupMenuItem(value: 'reset', child: Text('Reset')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress Bar
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progress',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${(state.progress * 100).toInt()}%',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: state.progress,
                  backgroundColor: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),

          // Image Display
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Base image
                      Image.file(
                        File(state.creation!.convertedPath),
                        fit: BoxFit.contain,
                      ),
                      // Completion overlay
                      if (state.isComplete)
                        Container(
                          color: Colors.black26,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: AppColors.success,
                                  size: 64,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Complete!',
                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Instructions
          if (state.selectedNumber != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.touch_app, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tap on region ${state.selectedNumber} in the image to fill it',
                        style: const TextStyle(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Color Palette
          Container(
            height: 100,
            padding: const EdgeInsets.only(bottom: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: state.palette.length,
              itemBuilder: (context, index) {
                final region = state.palette[index];
                final isSelected = state.selectedNumber == region.number;
                final isFilled = state.filledRegions.contains(region.number);

                return GestureDetector(
                  onTap: isFilled
                      ? null
                      : () {
                          ref.read(colorByNumberProvider(creationId).notifier).selectNumber(
                            isSelected ? null : region.number,
                          );
                          // Auto-fill for demo purposes
                          if (!isSelected) {
                            Future.delayed(const Duration(milliseconds: 100), () {
                              ref.read(colorByNumberProvider(creationId).notifier).fillRegion(region.number);
                            });
                          }
                        },
                  child: Container(
                    width: 70,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: isFilled ? region.color.withValues(alpha: 0.3) : region.color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: region.color.withValues(alpha: 0.4),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isFilled)
                          const Icon(Icons.check, color: Colors.white, size: 24)
                        else
                          Text(
                            '${region.number}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _getContrastColor(region.color),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          region.colorName,
                          style: TextStyle(
                            fontSize: 10,
                            color: _getContrastColor(region.color),
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _getContrastColor(Color color) {
    final luminance = color.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  Future<void> _shareCreation(BuildContext context, ColorByNumberState state) async {
    if (state.creation == null) return;
    try {
      await Share.shareXFiles(
        [XFile(state.creation!.convertedPath)],
        text: 'I completed this color-by-number with ColorMe!',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to share: $e')),
        );
      }
    }
  }

  void _handleMenuAction(BuildContext context, WidgetRef ref, String action) {
    final state = ref.read(colorByNumberProvider(creationId));
    switch (action) {
      case 'save':
        ref.read(colorByNumberProvider(creationId).notifier).saveProgress();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progress saved!')),
        );
        break;
      case 'share':
        _shareCreation(context, state);
        break;
      case 'reset':
        _confirmReset(context, ref);
        break;
    }
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Progress'),
        content: const Text('Are you sure you want to reset your progress? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(colorByNumberProvider(creationId).notifier).reset();
    }
  }
}
