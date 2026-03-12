/// Comprehensive integration tests for ColorMe mobile app.
///
/// Tests all major features:
/// 1. Home screen renders correctly with all UI elements
/// 2. Navigation: Home -> Gallery, Home -> Settings, bottom nav
/// 3. Convert screen: Line Art mode and Color by Number mode
/// 4. Gallery screen: filters, empty state
/// 5. Settings screen: API URL, output size, complexity, theme
/// 6. Convert flow: pick image -> set options -> convert -> result
/// 7. Color by Number flow: pick image -> convert -> result

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:colorme/app.dart';
import 'package:colorme/core/constants/app_constants.dart';
import 'package:colorme/data/models/models.dart';
import 'package:colorme/data/repositories/auth_repository.dart';
import 'package:colorme/data/services/services.dart';
import 'package:colorme/features/auth/providers/auth_provider.dart';
import 'package:colorme/features/convert/providers/convert_provider.dart';
import 'package:colorme/features/gallery/providers/gallery_provider.dart';
import 'package:colorme/features/home/providers/home_provider.dart';
import 'package:colorme/features/settings/providers/settings_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// =============================================================================
// Fake services
// =============================================================================

class FakeApiService extends ApiService {
  bool _healthy = true;
  final List<String> callLog = [];

  FakeApiService() : super(baseUrl: 'http://fake-api:8000');

  void setHealthy(bool healthy) => _healthy = healthy;

  @override
  Future<ApiResponse<Map<String, dynamic>>> healthCheck() async {
    callLog.add('healthCheck');
    return ApiResponse(
      success: _healthy,
      message: _healthy ? 'ok' : 'unhealthy',
      data: _healthy
          ? {
              'status': 'healthy',
              'version': '1.0.0',
              'device': 'cpu',
              'models_loaded': true,
              'ai_mode': 'local',
            }
          : null,
    );
  }

  @override
  Future<ApiResponse<List<StyleModel>>> getStyles() async {
    callLog.add('getStyles');
    return const ApiResponse(
      success: true,
      message: 'styles',
      data: StyleModel.defaults,
    );
  }

  @override
  Future<ApiResponse<ConvertResult>> convertImage({
    required File imageFile,
    required String style,
    int complexity = 50,
    int outputSize = 512,
    bool invert = false,
    bool useAi = false,
  }) async {
    callLog.add('convertImage:$style');
    final bytes = await _FakeImageHelper.makeTinyPng();
    return ApiResponse(
      success: true,
      message: 'ok',
      data: ConvertResult(
        imageBytes: bytes,
        styleUsed: style,
        processingTime: 0.5,
      ),
    );
  }

  @override
  Future<ApiResponse<ColorByNumberResult>> generateColorByNumber({
    required File imageFile,
    int numColors = 12,
    int outputSize = 512,
    bool showNumbers = true,
    int minRegionSize = 100,
  }) async {
    callLog.add('generateColorByNumber:$numColors');
    final bytes = await _FakeImageHelper.makeTinyPng();
    return ApiResponse(
      success: true,
      message: 'ok',
      data: ColorByNumberResult(
        outlineBytes: bytes,
        numberedBytes: bytes,
        palette: [
          const ColorRegionModel(
              number: 1,
              colorHex: '#FF0000',
              colorName: 'Red',
              pixelCount: 100),
          const ColorRegionModel(
              number: 2,
              colorHex: '#00FF00',
              colorName: 'Green',
              pixelCount: 200),
        ],
        processingTime: 0.3,
      ),
    );
  }

  @override
  Future<ApiResponse<void>> loadModels() async {
    callLog.add('loadModels');
    return const ApiResponse(success: true, message: 'Models loaded');
  }
}

class FakeStorageService extends StorageService {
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
  Future<List<CreationModel>> getAllCreations() async =>
      List.unmodifiable(_creations);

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

  void addCreation(CreationModel creation) {
    _idCounter += 1;
    _creations.add(creation.copyWith(id: _idCounter));
  }

  void clear() {
    _creations.clear();
    _idCounter = 0;
  }
}

class FakeImageService extends ImageService {
  FakeImageService(super.apiService, super.storageService);

  @override
  Future<File?> pickFromGallery() async => _FakeImageHelper.createTempImage();

  @override
  Future<File?> pickFromCamera() async => _FakeImageHelper.createTempImage();

  @override
  Future<CreationModel?> convertAndSave({
    required File imageFile,
    required String style,
    int complexity = 50,
    int outputSize = 512,
    bool invert = false,
    bool useAi = false,
  }) async {
    final file = await _FakeImageHelper.createTempImage();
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
    final file = await _FakeImageHelper.createTempImage();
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
  Future<void> saveColoringProgress(
      int creationId, String coloringData) async {}

  @override
  Future<void> saveColoredImage(int creationId, Uint8List imageBytes) async {}

  @override
  Future<bool> deleteCreation(CreationModel creation) async => true;

  @override
  Future<List<CreationModel>> getAllCreations() async => [];

  @override
  Future<List<CreationModel>> getRecentCreations({int limit = 10}) async => [];
}

class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository()
      : super(
          dio: Dio(BaseOptions(baseUrl: 'http://fake-api:8000')),
        );

  @override
  Future<bool> isLoggedIn() async => false;

  @override
  Future<UserModel?> getSavedUser() async => null;

  @override
  Future<AuthTokens?> getSavedTokens() async => null;

  @override
  Future<UserModel?> getCurrentUser() async => null;

  @override
  Future<String?> getAccessToken() async => null;
}

class _FakeImageHelper {
  static Uint8List? _cachedPng;

  static Future<Uint8List> makeTinyPng() async {
    if (_cachedPng != null) return _cachedPng!;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2), paint);
    final picture = recorder.endRecording();
    final image = await picture.toImage(2, 2);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    _cachedPng = byteData!.buffer.asUint8List();
    return _cachedPng!;
  }

  static Future<File> createTempImage() async {
    final file = File(
        '${Directory.systemTemp.path}/fake_${DateTime.now().microsecondsSinceEpoch}.png');
    final bytes = await makeTinyPng();
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}

// =============================================================================
// Helper: pump app with overrides
// =============================================================================

late FakeApiService fakeApi;
late FakeStorageService fakeStorage;
late FakeImageService fakeImageService;
late FakeAuthRepository fakeAuthRepo;

Future<void> pumpApp(WidgetTester tester) async {
  fakeApi = FakeApiService();
  fakeStorage = FakeStorageService();
  fakeImageService = FakeImageService(fakeApi, fakeStorage);
  fakeAuthRepo = FakeAuthRepository();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiServiceProvider.overrideWithValue(fakeApi),
        storageServiceProvider.overrideWithValue(fakeStorage),
        imageServiceProvider.overrideWithValue(fakeImageService),
        authRepositoryProvider.overrideWithValue(fakeAuthRepo),
        stylesProvider.overrideWith((ref) async => StyleModel.defaults),
        recentCreationsProvider.overrideWith((ref) async => []),
        apiHealthProvider.overrideWith((ref) async => true),
      ],
      child: const ColorMeApp(),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> pumpAppWithCreations(
    WidgetTester tester, List<CreationModel> creations) async {
  fakeApi = FakeApiService();
  fakeStorage = FakeStorageService();
  for (final c in creations) {
    fakeStorage.addCreation(c);
  }
  fakeImageService = FakeImageService(fakeApi, fakeStorage);
  fakeAuthRepo = FakeAuthRepository();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiServiceProvider.overrideWithValue(fakeApi),
        storageServiceProvider.overrideWithValue(fakeStorage),
        imageServiceProvider.overrideWithValue(fakeImageService),
        authRepositoryProvider.overrideWithValue(fakeAuthRepo),
        stylesProvider.overrideWith((ref) async => StyleModel.defaults),
        recentCreationsProvider.overrideWith((ref) async => creations),
        apiHealthProvider.overrideWith((ref) async => true),
      ],
      child: const ColorMeApp(),
    ),
  );

  await tester.pumpAndSettle();
}

// =============================================================================
// Tests
// =============================================================================

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Home Screen', () {
    testWidgets('renders app title and main UI elements', (tester) async {
      await pumpApp(tester);

      // App title
      expect(find.text(AppConstants.appName), findsWidgets);

      // Welcome text
      expect(find.text('Create Amazing\nColoring Pages'), findsOneWidget);
      expect(find.text('Transform your photos into beautiful line art'),
          findsOneWidget);

      // Quick action buttons
      expect(find.text('Camera'), findsOneWidget);
      // "Gallery" appears in both quick action card and bottom nav
      expect(find.text('Gallery'), findsWidgets);

      // Features section
      expect(find.text('Features'), findsOneWidget);
      expect(find.text('Line Art'), findsOneWidget);
      expect(find.text('Color by Number'), findsOneWidget);
      expect(find.text('Digital Coloring'), findsOneWidget);
      expect(find.text('Print & Share'), findsOneWidget);

      // Recent Creations section
      expect(find.text('Recent Creations'), findsOneWidget);
      expect(find.text('See All'), findsOneWidget);

      // Empty state when no creations (may need scroll to see it)
      await tester.scrollUntilVisible(
        find.text('No creations yet'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('No creations yet'), findsOneWidget);

      // Bottom nav bar
      expect(find.text('Home'), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsWidgets);
    });

    testWidgets('bottom nav bar: Gallery tab navigates to gallery',
        (tester) async {
      await pumpApp(tester);

      // Tap Gallery in bottom nav (use icon to avoid ambiguity with quick action)
      await tester.tap(find.byIcon(Icons.collections_outlined));
      await tester.pumpAndSettle();

      // Should see gallery screen
      expect(find.text('My Creations'), findsOneWidget);
    });

    testWidgets('bottom nav bar: Settings tab navigates to settings',
        (tester) async {
      await pumpApp(tester);

      // Tap Settings in bottom nav
      final settingsTab = find.text('Settings');
      expect(settingsTab, findsOneWidget);
      await tester.tap(settingsTab);
      await tester.pumpAndSettle();

      // Should see settings screen
      expect(find.text('API Settings'), findsOneWidget);
    });

    testWidgets('settings icon in app bar navigates to settings',
        (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text('API Settings'), findsOneWidget);
    });

    testWidgets('displays recent creations when data exists', (tester) async {
      final file = await _FakeImageHelper.createTempImage();
      final creations = [
        CreationModel(
          id: 1,
          originalPath: file.path,
          convertedPath: file.path,
          style: 'simple',
          type: CreationType.lineart,
          createdAt: DateTime.now(),
        ),
        CreationModel(
          id: 2,
          originalPath: file.path,
          convertedPath: file.path,
          style: 'color_by_number_12',
          type: CreationType.colorByNumber,
          createdAt: DateTime.now(),
        ),
      ];

      await pumpAppWithCreations(tester, creations);

      // Should NOT show empty state
      expect(find.text('No creations yet'), findsNothing);
    });
  });

  group('Navigation - Feature Cards', () {
    testWidgets('Line Art feature card picks image and opens convert screen',
        (tester) async {
      await pumpApp(tester);

      // Tap Line Art feature card
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      // Should navigate to convert screen
      expect(find.text('Create Coloring Page'), findsOneWidget);
    });

    testWidgets(
        'Color by Number feature card opens convert in colorByNumber mode',
        (tester) async {
      await pumpApp(tester);

      // Tap Color by Number
      final cbnButton = find.text('Color by Number');
      expect(cbnButton, findsWidgets);
      await tester.tap(cbnButton.first);
      await tester.pumpAndSettle();

      // Should navigate to convert screen with color by number mode active
      expect(find.text('Generate Color by Number'), findsOneWidget);
    });
  });

  group('Convert Screen', () {
    testWidgets('shows mode selector with Line Art and Color by Number',
        (tester) async {
      await pumpApp(tester);

      // Navigate to convert via Line Art
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      // Mode selector should show both options
      expect(find.text('Line Art'), findsWidgets); // tab + mode selector
      expect(find.text('Color by Number'), findsWidgets);
    });

    testWidgets('Line Art mode shows styles, complexity, and options',
        (tester) async {
      await pumpApp(tester);

      // Navigate to convert
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      // Style section
      expect(find.text('Style'), findsOneWidget);

      // Style selector should show default styles
      expect(find.text('Simple'), findsWidgets);

      // Scroll down to see more options
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();

      // Complexity slider
      expect(find.text('Line Complexity'), findsOneWidget);

      // Options section
      expect(find.text('Options'), findsOneWidget);
      expect(find.text('Invert Colors'), findsOneWidget);
      expect(find.text('Use AI Enhancement'), findsOneWidget);

      // Convert button (in bottom sheet, always visible)
      expect(find.text('Convert to Line Art'), findsOneWidget);
    });

    testWidgets('switching to Color by Number mode hides style options',
        (tester) async {
      await pumpApp(tester);

      // Navigate to convert
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      // Initially in Line Art mode - should show Style
      expect(find.text('Style'), findsOneWidget);

      // Switch to Color by Number mode - find by icon since text appears in multiple places
      final cbnModeButton = find.ancestor(
        of: find.text('Color by Number'),
        matching: find.byType(GestureDetector),
      );
      await tester.tap(cbnModeButton.first);
      await tester.pumpAndSettle();

      // Style section should be hidden
      expect(find.text('Style'), findsNothing);
      expect(find.text('Line Complexity'), findsNothing);
      expect(find.text('Invert Colors'), findsNothing);

      // Button should change text
      expect(find.text('Generate Color by Number'), findsOneWidget);
    });

    testWidgets('convert button triggers conversion and shows result',
        (tester) async {
      await pumpApp(tester);

      // Navigate to convert
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      // Tap convert button
      await tester.tap(find.text('Convert to Line Art'));
      await tester.pumpAndSettle();

      // After conversion, should show result buttons
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Start Coloring'), findsOneWidget);
    });

    testWidgets('close button navigates back to home', (tester) async {
      await pumpApp(tester);

      // Navigate to convert
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      // Tap close
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Should be back on home
      expect(find.text('Create Amazing\nColoring Pages'), findsOneWidget);
    });
  });

  group('Gallery Screen', () {
    testWidgets('shows empty state when no creations', (tester) async {
      await pumpApp(tester);

      // Navigate to gallery via bottom nav icon
      await tester.tap(find.byIcon(Icons.collections_outlined));
      await tester.pumpAndSettle();

      expect(find.text('My Creations'), findsOneWidget);

      // Filter chips
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Line Art'), findsOneWidget);
      expect(find.text('Color by Number'), findsOneWidget);

      // Empty state
      expect(
          find.textContaining('No creations yet'), findsOneWidget);
    });

    testWidgets('filter chips work correctly', (tester) async {
      await pumpApp(tester);

      // Navigate to gallery via bottom nav icon
      await tester.tap(find.byIcon(Icons.collections_outlined));
      await tester.pumpAndSettle();

      // Tap "Line Art" filter
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      expect(find.text('No line art creations yet.'), findsOneWidget);

      // Tap "Color by Number" filter
      await tester.tap(find.text('Color by Number'));
      await tester.pumpAndSettle();

      expect(
          find.text('No color-by-number creations yet.'), findsOneWidget);

      // Tap "All" to go back
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();

      expect(
          find.textContaining('No creations yet'), findsOneWidget);
    });

    testWidgets('Create New button navigates to home', (tester) async {
      await pumpApp(tester);

      // Navigate to gallery via bottom nav icon
      await tester.tap(find.byIcon(Icons.collections_outlined));
      await tester.pumpAndSettle();

      // Tap Create New
      await tester.tap(find.text('Create New'));
      await tester.pumpAndSettle();

      // Should be on home
      expect(find.text('Create Amazing\nColoring Pages'), findsOneWidget);
    });
  });

  group('Settings Screen', () {
    testWidgets('renders all settings sections', (tester) async {
      await pumpApp(tester);

      // Navigate to settings via app bar icon (first one)
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();

      // Top section visible
      expect(find.text('API Settings'), findsOneWidget);
      expect(find.text('Server URL'), findsOneWidget);
      expect(find.text('Test Connection'), findsOneWidget);

      // Scroll to find Output Size
      await tester.scrollUntilVisible(find.text('Output Size'), 100);
      await tester.pumpAndSettle();
      expect(find.text('Output Size'), findsOneWidget);

      // Scroll to find Theme
      await tester.scrollUntilVisible(find.text('Theme'), 100);
      await tester.pumpAndSettle();
      expect(find.text('Theme'), findsOneWidget);

      // Scroll to find app branding at bottom
      await tester.scrollUntilVisible(find.text('AI-Powered Coloring Book Maker'), 100);
      await tester.pumpAndSettle();
      expect(find.text('AI-Powered Coloring Book Maker'), findsOneWidget);
    });

    testWidgets('theme dialog opens and shows options', (tester) async {
      await pumpApp(tester);

      // Navigate to settings via app bar icon (first one)
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();

      // Scroll to Theme tile and tap
      await tester.scrollUntilVisible(find.text('Theme'), 100);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();

      // Dialog with theme options
      expect(find.text('System'), findsWidgets);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Follow device settings'), findsOneWidget);
      expect(find.text('Always light theme'), findsOneWidget);
      expect(find.text('Always dark theme'), findsOneWidget);
    });

    testWidgets('output size dialog opens and shows options', (tester) async {
      await pumpApp(tester);

      // Navigate to settings via app bar icon (first one)
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();

      // Scroll to Output Size tile and tap
      await tester.scrollUntilVisible(find.text('Output Size'), 100);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Output Size'));
      await tester.pumpAndSettle();

      // Dialog with size options
      expect(find.text('256px'), findsOneWidget);
      expect(find.text('Small, fast'), findsOneWidget);
      expect(find.text('768px'), findsOneWidget);
      expect(find.text('Maximum quality'), findsOneWidget);
    });

    testWidgets('server URL dialog opens', (tester) async {
      await pumpApp(tester);

      // Navigate to settings via app bar icon (first one)
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();

      // Tap Server URL tile
      await tester.tap(find.text('Server URL'));
      await tester.pumpAndSettle();

      // Dialog should show
      expect(find.text('Server URL'), findsWidgets);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });
  });

  group('End-to-end Convert Flow', () {
    testWidgets('Line Art: pick image -> convert -> get result',
        (tester) async {
      await pumpApp(tester);

      // 1. Tap Line Art feature card (picks image automatically)
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      // 2. Should be on convert screen with image loaded
      expect(find.text('Create Coloring Page'), findsOneWidget);
      expect(find.text('Convert to Line Art'), findsOneWidget);

      // 3. Change style to "Detailed"
      final detailedStyle = find.text('Detailed');
      if (detailedStyle.evaluate().isNotEmpty) {
        await tester.tap(detailedStyle.first);
        await tester.pumpAndSettle();
      }

      // 4. Tap convert
      await tester.tap(find.text('Convert to Line Art'));
      await tester.pumpAndSettle();

      // 5. Should show result actions
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Start Coloring'), findsOneWidget);
    });

    testWidgets('Color by Number: pick image -> convert -> get result',
        (tester) async {
      await pumpApp(tester);

      // 1. Tap Color by Number feature card
      final cbnButton = find.text('Color by Number');
      await tester.tap(cbnButton.first);
      await tester.pumpAndSettle();

      // 2. Should be on convert screen in CBN mode
      expect(find.text('Generate Color by Number'), findsOneWidget);

      // 3. Tap convert
      await tester.tap(find.text('Generate Color by Number'));
      await tester.pumpAndSettle();

      // 4. Should show result actions
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Start Coloring'), findsOneWidget);
    });

    testWidgets('Try Again resets and keeps image', (tester) async {
      await pumpApp(tester);

      // Navigate and convert
      await tester.tap(find.text('Line Art'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Convert to Line Art'));
      await tester.pumpAndSettle();

      // Tap Try Again
      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();

      // Should show convert button again (not result buttons)
      expect(find.text('Convert to Line Art'), findsOneWidget);
      expect(find.text('Start Coloring'), findsNothing);
    });
  });

  group('Camera quick action', () {
    testWidgets('Camera button picks image and navigates to convert',
        (tester) async {
      await pumpApp(tester);

      // Tap Camera quick action
      await tester.tap(find.text('Camera'));
      await tester.pumpAndSettle();

      // Should be on convert screen
      expect(find.text('Create Coloring Page'), findsOneWidget);
    });
  });

  group('See All navigation', () {
    testWidgets('See All navigates to gallery', (tester) async {
      await pumpApp(tester);

      // Tap See All
      await tester.tap(find.text('See All'));
      await tester.pumpAndSettle();

      // Should be on gallery
      expect(find.text('My Creations'), findsOneWidget);
    });
  });
}
