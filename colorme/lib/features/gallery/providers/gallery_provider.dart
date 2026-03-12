import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/services/services.dart';

/// Filter type for gallery
enum GalleryFilter { all, lineart, colorByNumber }

/// Gallery state
class GalleryState {
  final List<CreationModel> creations;
  final GalleryFilter filter;
  final bool isLoading;
  final String? error;

  const GalleryState({
    this.creations = const [],
    this.filter = GalleryFilter.all,
    this.isLoading = false,
    this.error,
  });

  GalleryState copyWith({
    List<CreationModel>? creations,
    GalleryFilter? filter,
    bool? isLoading,
    String? error,
  }) {
    return GalleryState(
      creations: creations ?? this.creations,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<CreationModel> get filteredCreations {
    switch (filter) {
      case GalleryFilter.all:
        return creations;
      case GalleryFilter.lineart:
        return creations.where((c) => c.type == CreationType.lineart).toList();
      case GalleryFilter.colorByNumber:
        return creations.where((c) => c.type == CreationType.colorByNumber).toList();
    }
  }
}

/// Gallery notifier
class GalleryNotifier extends StateNotifier<GalleryState> {
  final ImageService _imageService;

  GalleryNotifier(this._imageService) : super(const GalleryState()) {
    loadCreations();
  }

  Future<void> loadCreations() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final creations = await _imageService.getAllCreations();
      state = state.copyWith(creations: creations, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setFilter(GalleryFilter filter) {
    state = state.copyWith(filter: filter);
  }

  Future<void> deleteCreation(CreationModel creation) async {
    try {
      await _imageService.deleteCreation(creation);
      final updatedCreations = state.creations.where((c) => c.id != creation.id).toList();
      state = state.copyWith(creations: updatedCreations);
    } catch (e) {
      state = state.copyWith(error: 'Failed to delete: ${e.toString()}');
    }
  }
}

final galleryProvider = StateNotifierProvider<GalleryNotifier, GalleryState>((ref) {
  final imageService = ref.watch(imageServiceProvider);
  return GalleryNotifier(imageService);
});
