/// Application constants
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'ColorMe';
  static const String appVersion = '1.0.0';

  // API
  // NOTE: Update to production URL before deploying!
  // See: QUICK_START_RENDER.md Step 5 for deployment instructions
  // Example: 'https://colorme-api-xxx.onrender.com'
  static const String defaultApiUrl = 'http://localhost:8000';
  static const Duration apiTimeout = Duration(seconds: 60);

  // Image Settings
  static const int defaultOutputSize = 512;
  static const int maxOutputSize = 1024;
  static const int minOutputSize = 256;
  static const int defaultComplexity = 50;
  static const int defaultNumColors = 12;
  static const int minColors = 4;
  static const int maxColors = 24;

  // Storage
  static const String dbName = 'colorme.db';
  static const int dbVersion = 1;
  static const String creationsFolder = 'creations';

  // Cache
  static const Duration cacheDuration = Duration(days: 7);
  static const int maxCacheSize = 100; // MB

  // UI
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double borderRadius = 12.0;
  static const double cardElevation = 2.0;

  // Animation
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 350);
  static const Duration longAnimation = Duration(milliseconds: 500);

  // Coloring
  static const double defaultBrushSize = 10.0;
  static const double minBrushSize = 2.0;
  static const double maxBrushSize = 50.0;
  static const int maxUndoSteps = 50;
}

/// Route names
class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/';
  static const String convert = '/convert';
  static const String gallery = '/gallery';
  static const String coloring = '/coloring';
  static const String colorByNumber = '/color-by-number';
  static const String settings = '/settings';
  static const String profile = '/profile';
  static const String subscription = '/subscription';
}

/// Storage keys
class StorageKeys {
  StorageKeys._();

  static const String apiUrl = 'api_url';
  static const String defaultStyle = 'default_style';
  static const String outputSize = 'output_size';
  static const String complexity = 'complexity';
  static const String isDarkMode = 'is_dark_mode';
  static const String onboardingComplete = 'onboarding_complete';
}
