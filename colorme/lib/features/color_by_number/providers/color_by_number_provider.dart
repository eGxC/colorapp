import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/services/services.dart';

/// State for color-by-number screen
class ColorByNumberState {
  final CreationModel? creation;
  final List<ColorRegionModel> palette;
  final int? selectedNumber;
  final Set<int> filledRegions;
  final bool isLoading;
  final bool isSaving;
  final String? error;

  const ColorByNumberState({
    this.creation,
    this.palette = const [],
    this.selectedNumber,
    this.filledRegions = const {},
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  });

  ColorByNumberState copyWith({
    CreationModel? creation,
    List<ColorRegionModel>? palette,
    int? selectedNumber,
    Set<int>? filledRegions,
    bool? isLoading,
    bool? isSaving,
    String? error,
  }) {
    return ColorByNumberState(
      creation: creation ?? this.creation,
      palette: palette ?? this.palette,
      selectedNumber: selectedNumber,
      filledRegions: filledRegions ?? this.filledRegions,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: error,
    );
  }

  double get progress {
    if (palette.isEmpty) return 0;
    return filledRegions.length / palette.length;
  }

  bool get isComplete => palette.isNotEmpty && filledRegions.length >= palette.length;
}

/// Color-by-number notifier
class ColorByNumberNotifier extends StateNotifier<ColorByNumberState> {
  final StorageService _storageService;
  final ImageService _imageService;

  ColorByNumberNotifier(this._storageService, this._imageService) : super(const ColorByNumberState());

  Future<void> loadCreation(int id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final creation = await _storageService.getCreation(id);
      if (creation != null) {
        // Parse coloring data for filled regions
        Set<int> filledRegions = {};
        if (creation.coloringData != null) {
          try {
            final data = jsonDecode(creation.coloringData!) as Map<String, dynamic>;
            if (data['filled'] != null) {
              filledRegions = (data['filled'] as List).map((e) => e as int).toSet();
            }
          } catch (_) {}
        }

        // Generate color palette based on number of colors in style
        final numColors = _parseNumColors(creation.style);
        final palette = _generatePalette(numColors);

        state = state.copyWith(
          creation: creation,
          palette: palette,
          filledRegions: filledRegions,
          isLoading: false,
        );
      } else {
        state = state.copyWith(isLoading: false, error: 'Creation not found');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  int _parseNumColors(String style) {
    // Parse number from style like "color_by_number_12"
    final match = RegExp(r'(\d+)$').firstMatch(style);
    return match != null ? int.parse(match.group(1)!) : 12;
  }

  List<ColorRegionModel> _generatePalette(int numColors) {
    const baseColors = [
      (0xFFEF4444, 'Red'),
      (0xFFF97316, 'Orange'),
      (0xFFF59E0B, 'Amber'),
      (0xFFEAB308, 'Yellow'),
      (0xFF84CC16, 'Lime'),
      (0xFF22C55E, 'Green'),
      (0xFF14B8A6, 'Teal'),
      (0xFF06B6D4, 'Cyan'),
      (0xFF0EA5E9, 'Sky'),
      (0xFF3B82F6, 'Blue'),
      (0xFF6366F1, 'Indigo'),
      (0xFF8B5CF6, 'Violet'),
      (0xFFA855F7, 'Purple'),
      (0xFFD946EF, 'Fuchsia'),
      (0xFFEC4899, 'Pink'),
      (0xFFF43F5E, 'Rose'),
      (0xFF78716C, 'Stone'),
      (0xFF92400E, 'Brown'),
      (0xFF374151, 'Gray'),
      (0xFF000000, 'Black'),
    ];

    return List.generate(numColors.clamp(4, 20), (index) {
      final colorData = baseColors[index % baseColors.length];
      return ColorRegionModel(
        number: index + 1,
        colorHex: '#${colorData.$1.toRadixString(16).substring(2)}',
        colorName: colorData.$2,
        pixelCount: 1000,
      );
    });
  }

  void selectNumber(int? number) {
    state = state.copyWith(selectedNumber: number);
  }

  void fillRegion(int regionNumber) {
    if (state.selectedNumber == null || state.selectedNumber != regionNumber) return;

    final newFilled = {...state.filledRegions, regionNumber};
    state = state.copyWith(
      filledRegions: newFilled,
      selectedNumber: null,
    );
    _autoSave();
  }

  Future<void> _autoSave() async {
    if (state.creation == null) return;
    try {
      final data = jsonEncode({
        'filled': state.filledRegions.toList(),
      });
      await _imageService.saveColoringProgress(state.creation!.id!, data);
    } catch (_) {}
  }

  Future<void> saveProgress() async {
    if (state.creation == null) return;
    state = state.copyWith(isSaving: true);
    try {
      final data = jsonEncode({
        'filled': state.filledRegions.toList(),
      });
      await _imageService.saveColoringProgress(state.creation!.id!, data);
      state = state.copyWith(isSaving: false);
    } catch (e) {
      state = state.copyWith(isSaving: false, error: 'Failed to save: ${e.toString()}');
    }
  }

  void reset() {
    state = state.copyWith(filledRegions: {}, selectedNumber: null);
    _autoSave();
  }
}

final colorByNumberProvider = StateNotifierProvider.family<ColorByNumberNotifier, ColorByNumberState, int>((ref, id) {
  final storageService = ref.watch(storageServiceProvider);
  final imageService = ref.watch(imageServiceProvider);
  final notifier = ColorByNumberNotifier(storageService, imageService);
  notifier.loadCreation(id);
  return notifier;
});
