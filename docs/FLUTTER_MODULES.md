# ColorCraft - Flutter Module Map

Version: 1.0.0
Date: January 2025

---

## 1. Project Structure

```
colorcraft/
├── android/                           # Android platform code
├── ios/                               # iOS platform code
├── web/                               # Web platform code (optional)
├── assets/                            # Static assets
│   ├── images/                        # App images
│   ├── icons/                         # Custom icons
│   ├── animations/                    # Lottie animations
│   └── fonts/                         # Custom fonts
│
├── lib/                               # Dart source code
│   ├── main.dart                      # Entry point
│   ├── app.dart                       # App widget
│   │
│   ├── core/                          # Core infrastructure
│   │   ├── config/                    # Configuration
│   │   ├── constants/                 # App constants
│   │   ├── di/                        # Dependency injection
│   │   ├── error/                     # Error handling
│   │   ├── extensions/                # Dart extensions
│   │   ├── network/                   # HTTP client
│   │   ├── storage/                   # Local storage
│   │   ├── theme/                     # App theming
│   │   └── utils/                     # Utilities
│   │
│   ├── features/                      # Feature modules
│   │   ├── auth/                      # Authentication
│   │   ├── onboarding/                # First-time experience
│   │   ├── creation/                  # Image generation
│   │   ├── gallery/                   # User gallery
│   │   ├── subscription/              # Billing & credits
│   │   ├── settings/                  # User preferences
│   │   └── profile/                   # User profile
│   │
│   ├── shared/                        # Shared components
│   │   ├── widgets/                   # Reusable widgets
│   │   ├── providers/                 # Global providers
│   │   └── models/                    # Shared models
│   │
│   └── routing/                       # Navigation
│       ├── router.dart                # GoRouter config
│       ├── routes.dart                # Route definitions
│       └── guards/                    # Route guards
│
├── test/                              # Unit & widget tests
├── integration_test/                  # Integration tests
├── pubspec.yaml                       # Dependencies
├── analysis_options.yaml              # Lint rules
└── README.md
```

---

## 2. Core Module

### 2.1 Configuration

```dart
// lib/core/config/app_config.dart

import 'package:flutter_dotenv/flutter_dotenv.dart';

enum Environment { development, staging, production }

class AppConfig {
  static late Environment environment;
  static late String apiBaseUrl;
  static late String wsBaseUrl;
  static late String sentryDsn;

  static Future<void> initialize(Environment env) async {
    environment = env;

    await dotenv.load(fileName: '.env.${env.name}');

    apiBaseUrl = dotenv.env['API_BASE_URL'] ?? '';
    wsBaseUrl = dotenv.env['WS_BASE_URL'] ?? '';
    sentryDsn = dotenv.env['SENTRY_DSN'] ?? '';
  }

  static bool get isDevelopment => environment == Environment.development;
  static bool get isProduction => environment == Environment.production;
}
```

### 2.2 Constants

```dart
// lib/core/constants/app_constants.dart

class AppConstants {
  // Credit costs
  static const Map<String, int> styleCosts = {
    'simple': 1,
    'detailed': 2,
    'cartoon': 2,
    'realistic': 2,
    'pixel': 2,
    'minimalist': 1,
    'manga': 3,
    'zentangle': 3,
  };

  // Limits
  static const int maxImageSizeMB = 20;
  static const int maxPromptLength = 500;
  static const int maxFreeCredits = 3;

  // Durations
  static const Duration tokenRefreshThreshold = Duration(minutes: 5);
  static const Duration jobPollInterval = Duration(seconds: 2);
  static const Duration animationDuration = Duration(milliseconds: 300);

  // Storage keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userKey = 'user';
  static const String onboardingCompleteKey = 'onboarding_complete';
}
```

### 2.3 Dependency Injection

```dart
// lib/core/di/injection.dart

import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

final getIt = GetIt.instance;

@InjectableInit()
Future<void> configureDependencies() async => getIt.init();

// lib/core/di/modules/network_module.dart

@module
abstract class NetworkModule {
  @lazySingleton
  Dio provideDio(AuthInterceptor authInterceptor) {
    final dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    dio.interceptors.addAll([
      authInterceptor,
      LogInterceptor(requestBody: true, responseBody: true),
    ]);

    return dio;
  }

  @lazySingleton
  ApiClient provideApiClient(Dio dio) => ApiClient(dio);
}
```

### 2.4 Network Layer

```dart
// lib/core/network/api_client.dart

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'api_client.g.dart';

@RestApi()
abstract class ApiClient {
  factory ApiClient(Dio dio, {String baseUrl}) = _ApiClient;

  // Auth
  @POST('/auth/login')
  Future<AuthResponse> login(@Body() LoginRequest request);

  @POST('/auth/register')
  Future<AuthResponse> register(@Body() RegisterRequest request);

  @POST('/auth/refresh')
  Future<TokenResponse> refreshToken(@Body() RefreshRequest request);

  // Generation
  @POST('/generation/from-image')
  Future<JobResponse> createImageJob(@Body() ImageJobRequest request);

  @POST('/generation/from-text')
  Future<JobResponse> createTextJob(@Body() TextJobRequest request);

  @GET('/generation/jobs/{jobId}')
  Future<JobStatusResponse> getJobStatus(@Path() String jobId);

  // Gallery
  @GET('/gallery/assets')
  Future<AssetsResponse> getAssets({
    @Query('folder_id') String? folderId,
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  @GET('/gallery/assets/{assetId}')
  Future<AssetResponse> getAsset(@Path() String assetId);

  @DELETE('/gallery/assets/{assetId}')
  Future<void> deleteAsset(@Path() String assetId);

  // Billing
  @GET('/billing/credits')
  Future<CreditsResponse> getCredits();

  @POST('/billing/verify/apple')
  Future<PurchaseResponse> verifyApplePurchase(@Body() ApplePurchaseRequest request);

  @POST('/billing/verify/google')
  Future<PurchaseResponse> verifyGooglePurchase(@Body() GooglePurchaseRequest request);
}

// lib/core/network/auth_interceptor.dart

@injectable
class AuthInterceptor extends Interceptor {
  final TokenStorage _tokenStorage;
  final Dio _dio;

  AuthInterceptor(this._tokenStorage, @Named('plain') this._dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      // Try to refresh token
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken != null) {
        try {
          final response = await _dio.post(
            '/auth/refresh',
            data: {'refresh_token': refreshToken},
          );
          final newToken = response.data['access_token'];
          await _tokenStorage.saveAccessToken(newToken);

          // Retry original request
          final options = err.requestOptions;
          options.headers['Authorization'] = 'Bearer $newToken';
          final retryResponse = await _dio.fetch(options);
          return handler.resolve(retryResponse);
        } catch (_) {
          // Refresh failed, logout user
          await _tokenStorage.clear();
        }
      }
    }
    handler.next(err);
  }
}
```

### 2.5 Local Storage

```dart
// lib/core/storage/secure_storage.dart

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

@injectable
class SecureStorage {
  final FlutterSecureStorage _storage;

  SecureStorage() : _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  Future<void> write(String key, String value) =>
    _storage.write(key: key, value: value);

  Future<String?> read(String key) =>
    _storage.read(key: key);

  Future<void> delete(String key) =>
    _storage.delete(key: key);

  Future<void> deleteAll() =>
    _storage.deleteAll();
}

// lib/core/storage/token_storage.dart

@injectable
class TokenStorage {
  final SecureStorage _secureStorage;

  TokenStorage(this._secureStorage);

  Future<void> saveAccessToken(String token) =>
    _secureStorage.write(AppConstants.accessTokenKey, token);

  Future<String?> getAccessToken() =>
    _secureStorage.read(AppConstants.accessTokenKey);

  Future<void> saveRefreshToken(String token) =>
    _secureStorage.write(AppConstants.refreshTokenKey, token);

  Future<String?> getRefreshToken() =>
    _secureStorage.read(AppConstants.refreshTokenKey);

  Future<void> clear() async {
    await _secureStorage.delete(AppConstants.accessTokenKey);
    await _secureStorage.delete(AppConstants.refreshTokenKey);
  }
}
```

### 2.6 Theme

```dart
// lib/core/theme/app_theme.dart

import 'package:flutter/material.dart';

class AppTheme {
  static const _primaryColor = Color(0xFF6366F1);  // Indigo
  static const _secondaryColor = Color(0xFF8B5CF6); // Violet

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _primaryColor,
      brightness: Brightness.light,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: CardTheme(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
  );

  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _primaryColor,
      brightness: Brightness.dark,
    ),
    // ... similar customizations
  );
}
```

---

## 3. Feature Modules

### 3.1 Auth Feature

```
lib/features/auth/
├── data/
│   ├── datasources/
│   │   ├── auth_remote_datasource.dart
│   │   └── auth_local_datasource.dart
│   ├── models/
│   │   ├── login_request.dart
│   │   ├── register_request.dart
│   │   └── auth_response.dart
│   └── repositories/
│       └── auth_repository_impl.dart
│
├── domain/
│   ├── entities/
│   │   └── user.dart
│   ├── repositories/
│   │   └── auth_repository.dart
│   └── usecases/
│       ├── login_usecase.dart
│       ├── register_usecase.dart
│       └── logout_usecase.dart
│
└── presentation/
    ├── providers/
    │   └── auth_provider.dart
    ├── screens/
    │   ├── login_screen.dart
    │   ├── register_screen.dart
    │   └── forgot_password_screen.dart
    └── widgets/
        ├── social_login_button.dart
        └── password_field.dart
```

```dart
// lib/features/auth/presentation/providers/auth_provider.dart

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_provider.g.dart';

@freezed
class AuthState with _$AuthState {
  const factory AuthState.initial() = _Initial;
  const factory AuthState.loading() = _Loading;
  const factory AuthState.authenticated(User user) = _Authenticated;
  const factory AuthState.unauthenticated() = _Unauthenticated;
  const factory AuthState.error(String message) = _Error;
}

@riverpod
class AuthNotifier extends _$AuthNotifier {
  @override
  AuthState build() {
    _checkAuthStatus();
    return const AuthState.initial();
  }

  Future<void> _checkAuthStatus() async {
    final token = await ref.read(tokenStorageProvider).getAccessToken();
    if (token != null) {
      try {
        final user = await ref.read(userRepositoryProvider).getCurrentUser();
        state = AuthState.authenticated(user);
      } catch (_) {
        state = const AuthState.unauthenticated();
      }
    } else {
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> login(String email, String password) async {
    state = const AuthState.loading();
    try {
      final result = await ref.read(loginUseCaseProvider).call(
        LoginParams(email: email, password: password),
      );
      result.fold(
        (failure) => state = AuthState.error(failure.message),
        (user) => state = AuthState.authenticated(user),
      );
    } catch (e) {
      state = AuthState.error(e.toString());
    }
  }

  Future<void> logout() async {
    await ref.read(logoutUseCaseProvider).call();
    state = const AuthState.unauthenticated();
  }
}

// Convenience providers
@riverpod
bool isAuthenticated(IsAuthenticatedRef ref) {
  final authState = ref.watch(authNotifierProvider);
  return authState.maybeWhen(
    authenticated: (_) => true,
    orElse: () => false,
  );
}

@riverpod
User? currentUser(CurrentUserRef ref) {
  final authState = ref.watch(authNotifierProvider);
  return authState.maybeWhen(
    authenticated: (user) => user,
    orElse: () => null,
  );
}
```

### 3.2 Creation Feature

```
lib/features/creation/
├── data/
│   ├── datasources/
│   │   └── generation_remote_datasource.dart
│   ├── models/
│   │   ├── job_request.dart
│   │   ├── job_response.dart
│   │   └── style_config.dart
│   └── repositories/
│       └── generation_repository_impl.dart
│
├── domain/
│   ├── entities/
│   │   ├── generation_job.dart
│   │   ├── generation_style.dart
│   │   └── generated_image.dart
│   ├── repositories/
│   │   └── generation_repository.dart
│   └── usecases/
│       ├── create_from_image_usecase.dart
│       ├── create_from_text_usecase.dart
│       └── get_job_status_usecase.dart
│
└── presentation/
    ├── providers/
    │   ├── creation_provider.dart
    │   ├── style_provider.dart
    │   └── job_progress_provider.dart
    ├── screens/
    │   ├── create_screen.dart
    │   ├── photo_picker_screen.dart
    │   ├── text_prompt_screen.dart
    │   ├── style_selector_screen.dart
    │   ├── generation_progress_screen.dart
    │   └── result_preview_screen.dart
    └── widgets/
        ├── style_card.dart
        ├── progress_indicator.dart
        └── credit_cost_badge.dart
```

```dart
// lib/features/creation/presentation/providers/creation_provider.dart

@freezed
class CreationState with _$CreationState {
  const factory CreationState({
    @Default(CreationStep.idle) CreationStep currentStep,
    File? selectedImage,
    String? prompt,
    GenerationStyle? selectedStyle,
    GenerationJob? currentJob,
    GeneratedImage? result,
    String? errorMessage,
  }) = _CreationState;
}

enum CreationStep {
  idle,
  selectingSource,
  photoSelected,
  promptEntered,
  selectingStyle,
  generating,
  completed,
  error,
}

@riverpod
class CreationNotifier extends _$CreationNotifier {
  @override
  CreationState build() => const CreationState();

  void selectPhoto(File photo) {
    state = state.copyWith(
      currentStep: CreationStep.photoSelected,
      selectedImage: photo,
    );
  }

  void enterPrompt(String prompt) {
    state = state.copyWith(
      currentStep: CreationStep.promptEntered,
      prompt: prompt,
    );
  }

  void selectStyle(GenerationStyle style) {
    state = state.copyWith(
      selectedStyle: style,
      currentStep: CreationStep.selectingStyle,
    );
  }

  Future<void> startGeneration() async {
    final style = state.selectedStyle;
    if (style == null) return;

    state = state.copyWith(currentStep: CreationStep.generating);

    try {
      GenerationJob job;

      if (state.selectedImage != null) {
        // Image-based generation
        final result = await ref.read(createFromImageUseCaseProvider).call(
          CreateFromImageParams(
            image: state.selectedImage!,
            style: style,
          ),
        );
        job = result.getOrThrow();
      } else if (state.prompt != null) {
        // Text-based generation
        final result = await ref.read(createFromTextUseCaseProvider).call(
          CreateFromTextParams(
            prompt: state.prompt!,
            style: style,
          ),
        );
        job = result.getOrThrow();
      } else {
        throw StateError('No source selected');
      }

      state = state.copyWith(currentJob: job);

      // Start polling for progress
      await _pollJobStatus(job.id);

    } catch (e) {
      state = state.copyWith(
        currentStep: CreationStep.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> _pollJobStatus(String jobId) async {
    while (state.currentStep == CreationStep.generating) {
      await Future.delayed(AppConstants.jobPollInterval);

      final result = await ref.read(getJobStatusUseCaseProvider).call(jobId);
      result.fold(
        (failure) {
          state = state.copyWith(
            currentStep: CreationStep.error,
            errorMessage: failure.message,
          );
        },
        (job) {
          state = state.copyWith(currentJob: job);

          if (job.status == JobStatus.completed) {
            state = state.copyWith(
              currentStep: CreationStep.completed,
              result: job.result,
            );
          } else if (job.status == JobStatus.failed) {
            state = state.copyWith(
              currentStep: CreationStep.error,
              errorMessage: job.errorMessage,
            );
          }
        },
      );
    }
  }

  void reset() {
    state = const CreationState();
  }
}
```

### 3.3 Gallery Feature

```dart
// lib/features/gallery/presentation/providers/gallery_provider.dart

@riverpod
class GalleryNotifier extends _$GalleryNotifier {
  @override
  Future<PaginatedList<GeneratedAsset>> build({
    String? folderId,
    bool favoritesOnly = false,
  }) async {
    return _fetchAssets(cursor: null);
  }

  Future<PaginatedList<GeneratedAsset>> _fetchAssets({
    required String? cursor,
  }) async {
    final result = await ref.read(galleryRepositoryProvider).getAssets(
      folderId: folderId,
      favoritesOnly: favoritesOnly,
      cursor: cursor,
    );
    return result.getOrThrow();
  }

  Future<void> loadMore() async {
    final currentState = state;
    if (!currentState.hasValue) return;

    final currentData = currentState.value!;
    if (!currentData.hasMore) return;

    final moreData = await _fetchAssets(cursor: currentData.nextCursor);

    state = AsyncData(currentData.copyWith(
      items: [...currentData.items, ...moreData.items],
      nextCursor: moreData.nextCursor,
      hasMore: moreData.hasMore,
    ));
  }

  Future<void> toggleFavorite(String assetId) async {
    final currentState = state;
    if (!currentState.hasValue) return;

    final assets = currentState.value!.items;
    final index = assets.indexWhere((a) => a.id == assetId);
    if (index == -1) return;

    final asset = assets[index];
    final updatedAsset = asset.copyWith(isFavorite: !asset.isFavorite);

    // Optimistic update
    final updatedAssets = [...assets];
    updatedAssets[index] = updatedAsset;
    state = AsyncData(currentState.value!.copyWith(items: updatedAssets));

    // Sync with server
    try {
      await ref.read(galleryRepositoryProvider).updateAsset(
        assetId,
        isFavorite: updatedAsset.isFavorite,
      );
    } catch (e) {
      // Revert on failure
      state = currentState;
    }
  }

  Future<void> deleteAsset(String assetId) async {
    await ref.read(galleryRepositoryProvider).deleteAsset(assetId);

    // Remove from state
    state.whenData((data) {
      state = AsyncData(data.copyWith(
        items: data.items.where((a) => a.id != assetId).toList(),
      ));
    });
  }
}
```

### 3.4 Subscription Feature

```dart
// lib/features/subscription/presentation/providers/credits_provider.dart

@riverpod
class CreditsNotifier extends _$CreditsNotifier {
  @override
  Future<CreditsBalance> build() async {
    return _fetchCredits();
  }

  Future<CreditsBalance> _fetchCredits() async {
    final result = await ref.read(billingRepositoryProvider).getCredits();
    return result.getOrThrow();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = AsyncData(await _fetchCredits());
  }

  void deductCredits(int amount) {
    state.whenData((balance) {
      state = AsyncData(balance.copyWith(
        credits: balance.credits - amount,
      ));
    });
  }

  void addCredits(int amount) {
    state.whenData((balance) {
      state = AsyncData(balance.copyWith(
        credits: balance.credits + amount,
      ));
    });
  }
}

// lib/features/subscription/presentation/providers/purchase_provider.dart

@riverpod
class PurchaseNotifier extends _$PurchaseNotifier {
  late final InAppPurchase _iap;

  @override
  PurchaseState build() {
    _iap = InAppPurchase.instance;
    _initializePurchases();
    return const PurchaseState.initial();
  }

  void _initializePurchases() {
    _iap.purchaseStream.listen((purchases) {
      for (final purchase in purchases) {
        _handlePurchaseUpdate(purchase);
      }
    });
  }

  Future<void> purchaseSubscription(String productId) async {
    state = const PurchaseState.processing();

    final available = await _iap.isAvailable();
    if (!available) {
      state = const PurchaseState.error('Store not available');
      return;
    }

    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isEmpty) {
      state = const PurchaseState.error('Product not found');
      return;
    }

    final product = response.productDetails.first;
    final purchaseParam = PurchaseParam(productDetails: product);

    await _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> purchaseCredits(String productId) async {
    state = const PurchaseState.processing();

    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isEmpty) {
      state = const PurchaseState.error('Product not found');
      return;
    }

    final product = response.productDetails.first;
    final purchaseParam = PurchaseParam(productDetails: product);

    await _iap.buyConsumable(purchaseParam: purchaseParam);
  }

  Future<void> _handlePurchaseUpdate(PurchaseDetails purchase) async {
    if (purchase.status == PurchaseStatus.purchased ||
        purchase.status == PurchaseStatus.restored) {
      // Verify with backend
      final verified = await _verifyPurchase(purchase);
      if (verified) {
        await _iap.completePurchase(purchase);
        ref.invalidate(creditsNotifierProvider);
        state = const PurchaseState.completed();
      } else {
        state = const PurchaseState.error('Verification failed');
      }
    } else if (purchase.status == PurchaseStatus.error) {
      state = PurchaseState.error(purchase.error?.message ?? 'Purchase failed');
    }
  }

  Future<bool> _verifyPurchase(PurchaseDetails purchase) async {
    try {
      if (Platform.isIOS) {
        await ref.read(billingRepositoryProvider).verifyApplePurchase(
          receiptData: purchase.verificationData.localVerificationData,
          productId: purchase.productID,
        );
      } else {
        await ref.read(billingRepositoryProvider).verifyGooglePurchase(
          purchaseToken: purchase.verificationData.serverVerificationData,
          productId: purchase.productID,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
```

---

## 4. Shared Components

### 4.1 Widgets

```dart
// lib/shared/widgets/async_value_widget.dart

class AsyncValueWidget<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget Function()? loading;
  final Widget Function(Object error, StackTrace? stack)? error;

  const AsyncValueWidget({
    required this.value,
    required this.data,
    this.loading,
    this.error,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: data,
      loading: loading ?? () => const Center(child: CircularProgressIndicator()),
      error: error ?? (e, s) => Center(child: Text('Error: $e')),
    );
  }
}

// lib/shared/widgets/credit_badge.dart

class CreditBadge extends StatelessWidget {
  final int credits;
  final bool showIcon;

  const CreditBadge({
    required this.credits,
    this.showIcon = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(
              Icons.stars_rounded,
              size: 16,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            '$credits',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// lib/shared/widgets/cached_network_image.dart

class AppCachedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;

  const AppCachedImage({
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      placeholder: (context, url) => Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(color: Colors.white),
      ),
      errorWidget: (context, url, error) => const Icon(Icons.error),
    );
  }
}
```

### 4.2 Global Providers

```dart
// lib/shared/providers/connectivity_provider.dart

@riverpod
Stream<ConnectivityResult> connectivity(ConnectivityRef ref) {
  return Connectivity().onConnectivityChanged;
}

@riverpod
bool isOnline(IsOnlineRef ref) {
  final connectivity = ref.watch(connectivityProvider);
  return connectivity.when(
    data: (result) => result != ConnectivityResult.none,
    loading: () => true,
    error: (_, __) => true,
  );
}

// lib/shared/providers/app_lifecycle_provider.dart

@riverpod
class AppLifecycle extends _$AppLifecycle with WidgetsBindingObserver {
  @override
  AppLifecycleState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
    return AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    this.state = state;
  }
}
```

---

## 5. Routing

### 5.1 Router Configuration

```dart
// lib/routing/router.dart

import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isLoggedIn = authState.maybeWhen(
        authenticated: (_) => true,
        orElse: () => false,
      );
      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      final isOnboarding = state.matchedLocation == '/onboarding';

      // Check onboarding completion
      final hasCompletedOnboarding = ref.read(onboardingCompleteProvider);

      if (!hasCompletedOnboarding && !isOnboarding) {
        return '/onboarding';
      }

      if (!isLoggedIn && !isAuthRoute) {
        return '/auth/login';
      }

      if (isLoggedIn && isAuthRoute) {
        return '/';
      }

      return null;
    },
    routes: [
      // Onboarding
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Auth routes
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Main app shell
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          // Home/Create tab
          GoRoute(
            path: '/',
            builder: (context, state) => const CreateScreen(),
            routes: [
              GoRoute(
                path: 'photo-picker',
                builder: (context, state) => const PhotoPickerScreen(),
              ),
              GoRoute(
                path: 'text-prompt',
                builder: (context, state) => const TextPromptScreen(),
              ),
              GoRoute(
                path: 'style-selector',
                builder: (context, state) => const StyleSelectorScreen(),
              ),
              GoRoute(
                path: 'generating/:jobId',
                builder: (context, state) => GeneratingScreen(
                  jobId: state.pathParameters['jobId']!,
                ),
              ),
              GoRoute(
                path: 'result/:assetId',
                builder: (context, state) => ResultScreen(
                  assetId: state.pathParameters['assetId']!,
                ),
              ),
            ],
          ),

          // Gallery tab
          GoRoute(
            path: '/gallery',
            builder: (context, state) => const GalleryScreen(),
            routes: [
              GoRoute(
                path: 'asset/:assetId',
                builder: (context, state) => AssetDetailScreen(
                  assetId: state.pathParameters['assetId']!,
                ),
              ),
              GoRoute(
                path: 'folder/:folderId',
                builder: (context, state) => FolderScreen(
                  folderId: state.pathParameters['folderId']!,
                ),
              ),
            ],
          ),

          // Store tab
          GoRoute(
            path: '/store',
            builder: (context, state) => const StoreScreen(),
            routes: [
              GoRoute(
                path: 'subscription',
                builder: (context, state) => const SubscriptionScreen(),
              ),
              GoRoute(
                path: 'credits',
                builder: (context, state) => const CreditPacksScreen(),
              ),
            ],
          ),

          // Profile tab
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
            routes: [
              GoRoute(
                path: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
```

---

## 6. Dependencies (pubspec.yaml)

```yaml
name: colorcraft
description: AI-powered coloring book maker
version: 1.0.0+1

environment:
  sdk: '>=3.2.0 <4.0.0'
  flutter: '>=3.16.0'

dependencies:
  flutter:
    sdk: flutter

  # State Management
  flutter_riverpod: ^2.4.9
  riverpod_annotation: ^2.3.3

  # Routing
  go_router: ^13.0.0

  # Network
  dio: ^5.4.0
  retrofit: ^4.0.3
  json_annotation: ^4.8.1

  # Storage
  flutter_secure_storage: ^9.0.0
  shared_preferences: ^2.2.2
  hive_flutter: ^1.1.0

  # UI
  cached_network_image: ^3.3.1
  shimmer: ^3.0.0
  lottie: ^3.0.0
  flutter_svg: ^2.0.9

  # Images
  image_picker: ^1.0.7
  image_cropper: ^5.0.1
  photo_view: ^0.14.0

  # Payments
  in_app_purchase: ^3.1.13

  # Utils
  freezed_annotation: ^2.4.1
  dartz: ^0.10.1
  uuid: ^4.2.2
  intl: ^0.19.0
  connectivity_plus: ^5.0.2
  share_plus: ^7.2.1
  url_launcher: ^6.2.3
  permission_handler: ^11.2.0

  # Analytics & Monitoring
  firebase_core: ^2.24.2
  firebase_analytics: ^10.7.4
  firebase_crashlytics: ^3.4.9
  sentry_flutter: ^7.14.0

  # Environment
  flutter_dotenv: ^5.1.0

dev_dependencies:
  flutter_test:
    sdk: flutter

  # Code generation
  build_runner: ^2.4.8
  freezed: ^2.4.6
  json_serializable: ^6.7.1
  retrofit_generator: ^8.0.6
  riverpod_generator: ^2.3.9

  # Testing
  mocktail: ^1.0.1
  bloc_test: ^9.1.5
  golden_toolkit: ^0.15.0

  # Linting
  flutter_lints: ^3.0.1

flutter:
  uses-material-design: true

  assets:
    - assets/images/
    - assets/icons/
    - assets/animations/
    - .env.development
    - .env.staging
    - .env.production

  fonts:
    - family: Poppins
      fonts:
        - asset: assets/fonts/Poppins-Regular.ttf
        - asset: assets/fonts/Poppins-Medium.ttf
          weight: 500
        - asset: assets/fonts/Poppins-Bold.ttf
          weight: 700
```

---

## 7. Module Interaction Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        MODULE INTERACTION FLOW                               │
└─────────────────────────────────────────────────────────────────────────────┘

                              ┌──────────────┐
                              │    Router    │
                              │  (go_router) │
                              └──────┬───────┘
                                     │
                    ┌────────────────┼────────────────┐
                    │                │                │
                    ▼                ▼                ▼
            ┌───────────┐    ┌───────────┐    ┌───────────┐
            │  Create   │    │  Gallery  │    │   Store   │
            │  Screen   │    │  Screen   │    │  Screen   │
            └─────┬─────┘    └─────┬─────┘    └─────┬─────┘
                  │                │                │
                  │                │                │
      ┌───────────┴───────────┐    │    ┌──────────┴──────────┐
      │                       │    │    │                     │
      ▼                       ▼    ▼    ▼                     ▼
┌───────────┐           ┌───────────┐    ┌───────────┐   ┌───────────┐
│ Creation  │           │  Gallery  │    │  Credits  │   │ Purchase  │
│ Provider  │           │ Provider  │    │ Provider  │   │ Provider  │
└─────┬─────┘           └─────┬─────┘    └─────┬─────┘   └─────┬─────┘
      │                       │                │               │
      │   ┌───────────────────┴────────────────┴───────────────┘
      │   │
      ▼   ▼
┌──────────────────────────────────────────────────────────────────┐
│                         DOMAIN LAYER                              │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐               │
│  │ Use Cases   │  │  Entities   │  │ Repository  │               │
│  │             │  │             │  │ Interfaces  │               │
│  └──────┬──────┘  └─────────────┘  └──────┬──────┘               │
└─────────┼────────────────────────────────┼───────────────────────┘
          │                                │
          ▼                                ▼
┌──────────────────────────────────────────────────────────────────┐
│                          DATA LAYER                               │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐               │
│  │ Repository  │  │   Remote    │  │   Local     │               │
│  │   Impl      │  │ DataSource  │  │ DataSource  │               │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘               │
└─────────┼────────────────┼────────────────┼──────────────────────┘
          │                │                │
          │                ▼                ▼
          │         ┌─────────────┐  ┌─────────────┐
          │         │  API Client │  │   Hive DB   │
          │         │    (Dio)    │  │   Secure    │
          │         └──────┬──────┘  │   Storage   │
          │                │         └─────────────┘
          │                │
          │                ▼
          │         ┌─────────────────────────────────────┐
          └────────▶│           BACKEND API               │
                    │     (FastAPI + PostgreSQL)          │
                    └─────────────────────────────────────┘
```
