import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../../../data/services/services.dart';

/// Tool type for coloring
enum ColoringTool { brush, fill, eraser }

/// Single stroke/action for undo/redo
class ColoringAction {
  final ColoringTool tool;
  final Color color;
  final double brushSize;
  final List<Offset> points;
  final Offset? fillPoint;

  const ColoringAction({
    required this.tool,
    required this.color,
    required this.brushSize,
    this.points = const [],
    this.fillPoint,
  });

  Map<String, dynamic> toJson() {
    return {
      'tool': tool.name,
      'color': color.toARGB32(),
      'brushSize': brushSize,
      'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
      'fillPoint': fillPoint != null ? {'x': fillPoint!.dx, 'y': fillPoint!.dy} : null,
    };
  }

  factory ColoringAction.fromJson(Map<String, dynamic> json) {
    return ColoringAction(
      tool: ColoringTool.values.firstWhere((t) => t.name == json['tool']),
      color: Color(json['color'] as int),
      brushSize: (json['brushSize'] as num).toDouble(),
      points: (json['points'] as List)
          .map((p) => Offset((p['x'] as num).toDouble(), (p['y'] as num).toDouble()))
          .toList(),
      fillPoint: json['fillPoint'] != null
          ? Offset(
              (json['fillPoint']['x'] as num).toDouble(),
              (json['fillPoint']['y'] as num).toDouble(),
            )
          : null,
    );
  }
}

/// Coloring state
class ColoringState {
  final CreationModel? creation;
  final ColoringTool currentTool;
  final Color currentColor;
  final double brushSize;
  final List<ColoringAction> actions;
  final List<ColoringAction> undoneActions;
  final bool isLoading;
  final bool isSaving;
  final String? error;

  const ColoringState({
    this.creation,
    this.currentTool = ColoringTool.brush,
    this.currentColor = Colors.red,
    this.brushSize = 10.0,
    this.actions = const [],
    this.undoneActions = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  });

  ColoringState copyWith({
    CreationModel? creation,
    ColoringTool? currentTool,
    Color? currentColor,
    double? brushSize,
    List<ColoringAction>? actions,
    List<ColoringAction>? undoneActions,
    bool? isLoading,
    bool? isSaving,
    String? error,
  }) {
    return ColoringState(
      creation: creation ?? this.creation,
      currentTool: currentTool ?? this.currentTool,
      currentColor: currentColor ?? this.currentColor,
      brushSize: brushSize ?? this.brushSize,
      actions: actions ?? this.actions,
      undoneActions: undoneActions ?? this.undoneActions,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: error,
    );
  }

  bool get canUndo => actions.isNotEmpty;
  bool get canRedo => undoneActions.isNotEmpty;
}

/// Coloring notifier
class ColoringNotifier extends StateNotifier<ColoringState> {
  final StorageService _storageService;
  final ImageService _imageService;

  ColoringNotifier(this._storageService, this._imageService) : super(const ColoringState());

  Future<void> loadCreation(int id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final creation = await _storageService.getCreation(id);
      if (creation != null) {
        List<ColoringAction> actions = [];
        if (creation.coloringData != null) {
          final data = jsonDecode(creation.coloringData!) as List;
          actions = data.map((a) => ColoringAction.fromJson(a as Map<String, dynamic>)).toList();
        }
        state = state.copyWith(
          creation: creation,
          actions: actions,
          isLoading: false,
        );
      } else {
        state = state.copyWith(isLoading: false, error: 'Creation not found');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setTool(ColoringTool tool) {
    state = state.copyWith(currentTool: tool);
  }

  void setColor(Color color) {
    state = state.copyWith(currentColor: color);
  }

  void setBrushSize(double size) {
    state = state.copyWith(brushSize: size.clamp(AppConstants.minBrushSize, AppConstants.maxBrushSize));
  }

  void addAction(ColoringAction action) {
    final newActions = [...state.actions, action];
    if (newActions.length > AppConstants.maxUndoSteps) {
      newActions.removeAt(0);
    }
    state = state.copyWith(actions: newActions, undoneActions: []);
  }

  void undo() {
    if (!state.canUndo) return;
    final actions = [...state.actions];
    final undone = actions.removeLast();
    state = state.copyWith(
      actions: actions,
      undoneActions: [...state.undoneActions, undone],
    );
  }

  void redo() {
    if (!state.canRedo) return;
    final undoneActions = [...state.undoneActions];
    final action = undoneActions.removeLast();
    state = state.copyWith(
      actions: [...state.actions, action],
      undoneActions: undoneActions,
    );
  }

  void clear() {
    state = state.copyWith(actions: [], undoneActions: []);
  }

  Future<void> saveProgress() async {
    if (state.creation == null) return;
    state = state.copyWith(isSaving: true);
    try {
      final coloringData = jsonEncode(state.actions.map((a) => a.toJson()).toList());
      await _imageService.saveColoringProgress(state.creation!.id!, coloringData);
      state = state.copyWith(isSaving: false);
    } catch (e) {
      state = state.copyWith(isSaving: false, error: 'Failed to save: ${e.toString()}');
    }
  }

  Future<void> saveImage(Uint8List imageBytes) async {
    if (state.creation == null) return;
    state = state.copyWith(isSaving: true);
    try {
      await _imageService.saveColoredImage(state.creation!.id!, imageBytes);
      state = state.copyWith(isSaving: false);
    } catch (e) {
      state = state.copyWith(isSaving: false, error: 'Failed to save image: ${e.toString()}');
    }
  }
}

final coloringProvider = StateNotifierProvider.family<ColoringNotifier, ColoringState, int>((ref, id) {
  final storageService = ref.watch(storageServiceProvider);
  final imageService = ref.watch(imageServiceProvider);
  final notifier = ColoringNotifier(storageService, imageService);
  notifier.loadCreation(id);
  return notifier;
});

/// Color palette provider
final colorPaletteProvider = Provider<List<Color>>((ref) {
  return AppColors.coloringPalette;
});
