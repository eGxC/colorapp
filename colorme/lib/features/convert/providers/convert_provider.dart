import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/services/services.dart';

/// State for convert screen
class ConvertState {
  final File? imageFile;
  final String selectedStyle;
  final int complexity;
  final int outputSize;
  final bool invert;
  final bool useAi;
  final bool isConverting;
  final CreationModel? result;
  final String? error;
  final ConvertMode mode;

  const ConvertState({
    this.imageFile,
    this.selectedStyle = 'simple',
    this.complexity = 50,
    this.outputSize = 512,
    this.invert = false,
    this.useAi = false,
    this.isConverting = false,
    this.result,
    this.error,
    this.mode = ConvertMode.lineart,
  });

  ConvertState copyWith({
    File? imageFile,
    String? selectedStyle,
    int? complexity,
    int? outputSize,
    bool? invert,
    bool? useAi,
    bool? isConverting,
    CreationModel? result,
    String? error,
    ConvertMode? mode,
  }) {
    return ConvertState(
      imageFile: imageFile ?? this.imageFile,
      selectedStyle: selectedStyle ?? this.selectedStyle,
      complexity: complexity ?? this.complexity,
      outputSize: outputSize ?? this.outputSize,
      invert: invert ?? this.invert,
      useAi: useAi ?? this.useAi,
      isConverting: isConverting ?? this.isConverting,
      result: result ?? this.result,
      error: error,
      mode: mode ?? this.mode,
    );
  }
}

enum ConvertMode { lineart, colorByNumber }

/// Provider for convert screen state
class ConvertNotifier extends StateNotifier<ConvertState> {
  final ImageService _imageService;

  ConvertNotifier(this._imageService) : super(const ConvertState());

  void setImageFile(File file) {
    state = state.copyWith(imageFile: file, result: null, error: null);
  }

  void setMode(ConvertMode mode) {
    state = state.copyWith(mode: mode);
  }

  void setStyle(String styleId) {
    state = state.copyWith(selectedStyle: styleId);
  }

  void setComplexity(int complexity) {
    state = state.copyWith(complexity: complexity);
  }

  void setOutputSize(int size) {
    state = state.copyWith(outputSize: size);
  }

  void setInvert(bool invert) {
    state = state.copyWith(invert: invert);
  }

  void setUseAi(bool useAi) {
    state = state.copyWith(useAi: useAi);
  }

  Future<void> convert() async {
    if (state.imageFile == null) return;

    state = state.copyWith(isConverting: true, error: null);

    try {
      CreationModel? result;

      if (state.mode == ConvertMode.lineart) {
        result = await _imageService.convertAndSave(
          imageFile: state.imageFile!,
          style: state.selectedStyle,
          complexity: state.complexity,
          outputSize: state.outputSize,
          invert: state.invert,
          useAi: state.useAi,
        );
      } else {
        result = await _imageService.generateColorByNumberAndSave(
          imageFile: state.imageFile!,
          numColors: 12,
          outputSize: state.outputSize,
        );
      }

      if (result != null) {
        state = state.copyWith(isConverting: false, result: result);
      } else {
        state = state.copyWith(
          isConverting: false,
          error: 'Conversion failed. Please try again.',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isConverting: false,
        error: 'Error: ${e.toString()}',
      );
    }
  }

  void reset() {
    state = const ConvertState();
  }
}

final convertProvider = StateNotifierProvider<ConvertNotifier, ConvertState>((ref) {
  final imageService = ref.watch(imageServiceProvider);
  return ConvertNotifier(imageService);
});

/// Provider for available styles
final stylesProvider = FutureProvider<List<StyleModel>>((ref) async {
  final apiService = ref.watch(apiServiceProvider);
  final result = await apiService.getStyles();
  return result.data ?? StyleModel.defaults;
});
