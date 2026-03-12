import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/coloring_provider.dart';

class ColoringScreen extends ConsumerStatefulWidget {
  final int creationId;

  const ColoringScreen({super.key, required this.creationId});

  @override
  ConsumerState<ColoringScreen> createState() => _ColoringScreenState();
}

class _ColoringScreenState extends ConsumerState<ColoringScreen> {
  final GlobalKey _canvasKey = GlobalKey();
  List<Offset> _currentStroke = [];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(coloringProvider(widget.creationId));
    final palette = ref.watch(colorPaletteProvider);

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
        title: const Text('Color'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () async {
            if (!mounted) return;

            try {
              await ref.read(coloringProvider(widget.creationId).notifier).saveProgress();

              if (!mounted) return;

              final state = ref.read(coloringProvider(widget.creationId));

              // Se houve erro ao salvar, mostrar mensagem e NÃO fechar
              if (state.error != null && state.error!.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Save error: ${state.error}'),
                    backgroundColor: AppColors.error,
                    duration: const Duration(seconds: 3),
                  ),
                );
                return; // Não fecha a tela se save falhou
              }

              // Se save foi bem-sucedido, fechar
              if (context.mounted) context.pop();
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Unexpected error: ${e.toString()}'),
                    backgroundColor: AppColors.error,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            onPressed: state.canUndo
                ? () => ref.read(coloringProvider(widget.creationId).notifier).undo()
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            onPressed: state.canRedo
                ? () => ref.read(coloringProvider(widget.creationId).notifier).redo()
                : null,
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _handleMenuAction(value, state),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'save', child: Text('Save')),
              const PopupMenuItem(value: 'share', child: Text('Share')),
              const PopupMenuItem(value: 'clear', child: Text('Clear All')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Canvas Area
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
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
                child: RepaintBoundary(
                  key: _canvasKey,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Background: Line art image
                      Image.file(
                        File(state.creation!.convertedPath),
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const Center(
                          child: Icon(Icons.broken_image, size: 64),
                        ),
                      ),
                      // Foreground: Drawing canvas
                      GestureDetector(
                        onPanStart: (details) => _onPanStart(details, state),
                        onPanUpdate: (details) => _onPanUpdate(details, state),
                        onPanEnd: (details) => _onPanEnd(state),
                        onTapUp: (details) => _onTap(details, state),
                        child: CustomPaint(
                          painter: ColoringPainter(
                            actions: state.actions,
                            currentStroke: _currentStroke,
                            currentColor: state.currentColor,
                            currentBrushSize: state.brushSize,
                            currentTool: state.currentTool,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Tool Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ToolButton(
                  icon: Icons.brush,
                  label: 'Brush',
                  isSelected: state.currentTool == ColoringTool.brush,
                  onTap: () => ref.read(coloringProvider(widget.creationId).notifier).setTool(ColoringTool.brush),
                ),
                _ToolButton(
                  icon: Icons.format_color_fill,
                  label: 'Fill',
                  isSelected: state.currentTool == ColoringTool.fill,
                  onTap: () => ref.read(coloringProvider(widget.creationId).notifier).setTool(ColoringTool.fill),
                ),
                _ToolButton(
                  icon: Icons.auto_fix_high,
                  label: 'Eraser',
                  isSelected: state.currentTool == ColoringTool.eraser,
                  onTap: () => ref.read(coloringProvider(widget.creationId).notifier).setTool(ColoringTool.eraser),
                ),
              ],
            ),
          ),

          // Brush Size Slider (only for brush and eraser)
          if (state.currentTool != ColoringTool.fill)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 8),
                  Expanded(
                    child: Slider(
                      value: state.brushSize,
                      min: AppConstants.minBrushSize,
                      max: AppConstants.maxBrushSize,
                      onChanged: (value) {
                        ref.read(coloringProvider(widget.creationId).notifier).setBrushSize(value);
                      },
                    ),
                  ),
                  const Icon(Icons.circle, size: 24),
                ],
              ),
            ),

          // Color Palette
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: palette.length,
              itemBuilder: (context, index) {
                final color = palette[index];
                final isSelected = color.toARGB32() == state.currentColor.toARGB32();
                return GestureDetector(
                  onTap: () => ref.read(coloringProvider(widget.creationId).notifier).setColor(color),
                  child: Container(
                    width: 44,
                    height: 44,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.grey.shade300,
                        width: isSelected ? 3 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.4),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _onPanStart(DragStartDetails details, ColoringState state) {
    if (state.currentTool == ColoringTool.fill) return;
    setState(() {
      _currentStroke = [details.localPosition];
    });
  }

  void _onPanUpdate(DragUpdateDetails details, ColoringState state) {
    if (state.currentTool == ColoringTool.fill) return;
    setState(() {
      _currentStroke = [..._currentStroke, details.localPosition];
    });
  }

  void _onPanEnd(ColoringState state) {
    if (state.currentTool == ColoringTool.fill || _currentStroke.isEmpty) return;

    final action = ColoringAction(
      tool: state.currentTool,
      color: state.currentTool == ColoringTool.eraser ? Colors.white : state.currentColor,
      brushSize: state.brushSize,
      points: List.from(_currentStroke),
    );

    ref.read(coloringProvider(widget.creationId).notifier).addAction(action);
    setState(() {
      _currentStroke = [];
    });
  }

  void _onTap(TapUpDetails details, ColoringState state) {
    if (state.currentTool != ColoringTool.fill) return;

    final action = ColoringAction(
      tool: ColoringTool.fill,
      color: state.currentColor,
      brushSize: state.brushSize,
      fillPoint: details.localPosition,
    );

    ref.read(coloringProvider(widget.creationId).notifier).addAction(action);
  }

  Future<void> _handleMenuAction(String action, ColoringState state) async {
    switch (action) {
      case 'save':
        await ref.read(coloringProvider(widget.creationId).notifier).saveProgress();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Saved!')),
          );
        }
        break;
      case 'share':
        if (state.creation != null) {
          await Share.shareXFiles(
            [XFile(state.creation!.convertedPath)],
            text: 'Check out my coloring page!',
          );
        }
        break;
      case 'clear':
        ref.read(coloringProvider(widget.creationId).notifier).clear();
        break;
    }
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToolButton({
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for the coloring canvas (draws on transparent layer over image)
class ColoringPainter extends CustomPainter {
  final List<ColoringAction> actions;
  final List<Offset> currentStroke;
  final Color currentColor;
  final double currentBrushSize;
  final ColoringTool currentTool;

  ColoringPainter({
    required this.actions,
    required this.currentStroke,
    required this.currentColor,
    required this.currentBrushSize,
    required this.currentTool,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw all completed actions (on transparent background)
    for (final action in actions) {
      _drawAction(canvas, action);
    }

    // Draw current stroke
    if (currentStroke.isNotEmpty && currentTool != ColoringTool.fill) {
      _drawStroke(
        canvas,
        currentStroke,
        currentTool == ColoringTool.eraser ? Colors.white : currentColor,
        currentBrushSize,
      );
    }
  }

  void _drawAction(Canvas canvas, ColoringAction action) {
    if (action.tool == ColoringTool.fill && action.fillPoint != null) {
      // Simple fill - just draw a circle for now
      // Real flood fill would require image processing
      canvas.drawCircle(
        action.fillPoint!,
        50,
        Paint()
          ..color = action.color
          ..style = PaintingStyle.fill,
      );
    } else {
      _drawStroke(canvas, action.points, action.color, action.brushSize);
    }
  }

  void _drawStroke(Canvas canvas, List<Offset> points, Color color, double brushSize) {
    if (points.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = brushSize
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (points.length == 1) {
      canvas.drawCircle(points.first, brushSize / 2, paint..style = PaintingStyle.fill);
      return;
    }

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ColoringPainter oldDelegate) {
    return oldDelegate.actions.length != actions.length ||
        oldDelegate.currentStroke.length != currentStroke.length ||
        oldDelegate.currentColor != currentColor ||
        oldDelegate.currentBrushSize != currentBrushSize;
  }
}
