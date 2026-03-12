import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/utils/image_utils.dart';
import '../models/models.dart';
import 'api_service.dart';
import 'storage_service.dart';

/// Image service for handling image operations
class ImageService {
  final ImagePicker _picker = ImagePicker();
  final ApiService _apiService;
  final StorageService _storageService;

  ImageService(this._apiService, this._storageService);

  /// Pick image from gallery
  Future<File?> pickFromGallery() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 90,
    );
    if (image == null) return null;
    return File(image.path);
  }

  /// Pick image from camera
  Future<File?> pickFromCamera() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 90,
    );
    if (image == null) return null;
    return File(image.path);
  }

  /// Convert image to line art and save
  Future<CreationModel?> convertAndSave({
    required File imageFile,
    required String style,
    int complexity = 50,
    int outputSize = 512,
    bool invert = false,
    bool useAi = false,
  }) async {
    // Call API
    final result = await _apiService.convertImage(
      imageFile: imageFile,
      style: style,
      complexity: complexity,
      outputSize: outputSize,
      invert: invert,
      useAi: useAi,
    );

    if (!result.success || result.data == null) {
      return null;
    }

    // Save original image
    final originalBytes = await imageFile.readAsBytes();
    final originalPath = await ImageUtils.saveImageToFile(
      originalBytes,
      filename: ImageUtils.generateFilename(prefix: 'original'),
    );

    // Save converted image
    final convertedPath = await ImageUtils.saveImageToFile(
      result.data!.imageBytes,
      filename: ImageUtils.generateFilename(prefix: 'lineart'),
    );

    // Create and save creation record
    final creation = CreationModel(
      originalPath: originalPath,
      convertedPath: convertedPath,
      style: result.data!.styleUsed,
      type: CreationType.lineart,
      createdAt: DateTime.now(),
    );

    final id = await _storageService.insertCreation(creation);
    return creation.copyWith(id: id);
  }

  /// Generate color-by-number and save
  Future<CreationModel?> generateColorByNumberAndSave({
    required File imageFile,
    int numColors = 12,
    int outputSize = 512,
    bool showNumbers = true,
    int minRegionSize = 100,
  }) async {
    // Call API
    final result = await _apiService.generateColorByNumber(
      imageFile: imageFile,
      numColors: numColors,
      outputSize: outputSize,
      showNumbers: showNumbers,
      minRegionSize: minRegionSize,
    );

    if (!result.success || result.data == null) {
      return null;
    }

    // Save original image
    final originalBytes = await imageFile.readAsBytes();
    final originalPath = await ImageUtils.saveImageToFile(
      originalBytes,
      filename: ImageUtils.generateFilename(prefix: 'original'),
    );

    // Save numbered image
    final convertedPath = await ImageUtils.saveImageToFile(
      result.data!.numberedBytes,
      filename: ImageUtils.generateFilename(prefix: 'colorbynumber'),
    );

    // Create and save creation record
    final creation = CreationModel(
      originalPath: originalPath,
      convertedPath: convertedPath,
      style: 'color_by_number_$numColors',
      type: CreationType.colorByNumber,
      createdAt: DateTime.now(),
    );

    final id = await _storageService.insertCreation(creation);
    return creation.copyWith(id: id);
  }

  /// Save coloring progress
  Future<void> saveColoringProgress(int creationId, String coloringData) async {
    await _storageService.updateColoringData(creationId, coloringData);
  }

  /// Save colored image
  Future<void> saveColoredImage(int creationId, Uint8List imageBytes) async {
    final coloredPath = await ImageUtils.saveImageToFile(
      imageBytes,
      filename: ImageUtils.generateFilename(prefix: 'colored'),
    );
    await _storageService.updateColoredPath(creationId, coloredPath);
  }

  /// Delete creation and its files
  Future<bool> deleteCreation(CreationModel creation) async {
    // Delete files
    await ImageUtils.deleteImageFile(creation.originalPath);
    await ImageUtils.deleteImageFile(creation.convertedPath);
    if (creation.coloredPath != null) {
      await ImageUtils.deleteImageFile(creation.coloredPath!);
    }

    // Delete from database
    if (creation.id != null) {
      await _storageService.deleteCreation(creation.id!);
    }

    return true;
  }

  /// Get all creations
  Future<List<CreationModel>> getAllCreations() async {
    return await _storageService.getAllCreations();
  }

  /// Get recent creations
  Future<List<CreationModel>> getRecentCreations({int limit = 10}) async {
    return await _storageService.getRecentCreations(limit: limit);
  }
}

/// Provider for image service
final imageServiceProvider = Provider<ImageService>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  final storageService = ref.watch(storageServiceProvider);
  return ImageService(apiService, storageService);
});
