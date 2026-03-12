import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:colorme/app.dart';
import 'package:colorme/core/constants/app_constants.dart';
import 'package:colorme/data/models/models.dart';
import 'package:colorme/data/services/services.dart';
import 'package:colorme/features/convert/providers/convert_provider.dart';
import 'package:colorme/features/convert/screens/convert_screen.dart';
import 'package:colorme/features/home/providers/home_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class _FakeApiService extends ApiService {
  _FakeApiService() : super(baseUrl: AppConstants.defaultApiUrl);

  @override
  Future<ApiResponse<Map<String, dynamic>>> healthCheck() async {
    return const ApiResponse(success: true, message: 'ok', data: {});
  }

  @override
  Future<ApiResponse<List<StyleModel>>> getStyles() async {
    return const ApiResponse(
      success: true,
      message: 'styles',
      data: StyleModel.defaults,
    );
  }
}

class _FakeStorageService extends StorageService {
  final List<CreationModel> _creations = [];
  int _idCounter = 0;

  @override
  Future<int> insertCreation(CreationModel creation) async {
    _idCounter += 1;
    _creations.add(creation.copyWith(id: _idCounter));
    return _idCounter;
  }

  @override
  Future<int> updateCreation(CreationModel creation) async {
    final index = _creations.indexWhere((c) => c.id == creation.id);
    if (index != -1) {
      _creations[index] = creation;
      return 1;
    }
    return 0;
  }

  @override
  Future<int> deleteCreation(int id) async {
    _creations.removeWhere((c) => c.id == id);
    return 1;
  }

  @override
  Future<List<CreationModel>> getAllCreations() async => _creations;

  @override
  Future<List<CreationModel>> getCreationsByType(CreationType type) async {
    return _creations.where((c) => c.type == type).toList();
  }

  @override
  Future<CreationModel?> getCreation(int id) async {
    try {
      return _creations.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<CreationModel>> getRecentCreations({int limit = 10}) async {
    return _creations.take(limit).toList();
  }

  @override
  Future<int> getCreationCount() async => _creations.length;

  @override
  Future<void> updateColoringData(int id, String coloringData) async {}

  @override
  Future<void> updateColoredPath(int id, String coloredPath) async {}

  @override
  Future<void> close() async {}
}

class _FakeImageService extends ImageService {
  _FakeImageService(super.apiService, super.storageService);

  static Future<Uint8List> _makeTinyPng() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2), paint);
    final picture = recorder.endRecording();
    final image = await picture.toImage(2, 2);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  static final Future<Uint8List> _tinyPng = _makeTinyPng();

  Future<File> _createTempImage() async {
    final file = File('${Directory.systemTemp.path}/fake_${DateTime.now().microsecondsSinceEpoch}.png');
    final bytes = await _tinyPng;
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  @override
  Future<File?> pickFromGallery() async => _createTempImage();

  @override
  Future<File?> pickFromCamera() async => _createTempImage();

  @override
  Future<CreationModel?> convertAndSave({
    required File imageFile,
    required String style,
    int complexity = 50,
    int outputSize = 512,
    bool invert = false,
    bool useAi = false,
  }) async {
    final file = await _createTempImage();
    return CreationModel(
      id: 1,
      originalPath: imageFile.path,
      convertedPath: file.path,
      style: style,
      type: CreationType.lineart,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<CreationModel?> generateColorByNumberAndSave({
    required File imageFile,
    int numColors = 12,
    int outputSize = 512,
    bool showNumbers = true,
    int minRegionSize = 100,
  }) async {
    final file = await _createTempImage();
    return CreationModel(
      id: 2,
      originalPath: imageFile.path,
      convertedPath: file.path,
      style: 'color_by_number_$numColors',
      type: CreationType.colorByNumber,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> saveColoringProgress(int creationId, String coloringData) async {}

  @override
  Future<void> saveColoredImage(int creationId, Uint8List imageBytes) async {}

  @override
  Future<bool> deleteCreation(CreationModel creation) async => true;

  @override
  Future<List<CreationModel>> getAllCreations() async => [];

  @override
  Future<List<CreationModel>> getRecentCreations({int limit = 10}) async => [];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Color by Number quick action opens convert in correct mode', (tester) async {
    final api = _FakeApiService();
    final storage = _FakeStorageService();
    final imageService = _FakeImageService(api, storage);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiServiceProvider.overrideWithValue(api),
          storageServiceProvider.overrideWithValue(storage),
          imageServiceProvider.overrideWithValue(imageService),
          stylesProvider.overrideWith((ref) async => StyleModel.defaults),
          recentCreationsProvider.overrideWith((ref) async => []),
        ],
        child: const ColorMeApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Tap the Color by Number feature card.
    final colorByNumberTile = find.text('Color by Number');
    expect(colorByNumberTile, findsWidgets);
    await tester.tap(colorByNumberTile.first);
    await tester.pumpAndSettle();

    // Verify we navigated to convert screen in color-by-number mode.
    expect(find.text('Generate Color by Number'), findsOneWidget);

    // Ensure the provider captured the desired mode.
    final convertState = tester.state<ConsumerState<ConvertScreen>>(find.byType(ConvertScreen));
    expect(convertState.ref.read(convertProvider).mode, ConvertMode.colorByNumber);
  });
}
