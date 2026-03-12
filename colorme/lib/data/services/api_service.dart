import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../repositories/auth_repository.dart';
import '../../core/constants/app_constants.dart';

/// API response wrapper
class ApiResponse<T> {
  final bool success;
  final String message;
  final T? data;
  final String? errorCode;

  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.errorCode,
  });
}

/// Convert response from API
class ConvertResult {
  final Uint8List imageBytes;
  final String styleUsed;
  final double processingTime;
  final int? creditsUsed;
  final int? creditsRemaining;

  const ConvertResult({
    required this.imageBytes,
    required this.styleUsed,
    required this.processingTime,
    this.creditsUsed,
    this.creditsRemaining,
  });
}

/// Color-by-number result from API
class ColorByNumberResult {
  final Uint8List outlineBytes;
  final Uint8List numberedBytes;
  final List<ColorRegionModel> palette;
  final double processingTime;
  final int? creditsUsed;
  final int? creditsRemaining;

  const ColorByNumberResult({
    required this.outlineBytes,
    required this.numberedBytes,
    required this.palette,
    required this.processingTime,
    this.creditsUsed,
    this.creditsRemaining,
  });
}

/// API Service for ColorCraft backend
class ApiService {
  late final Dio _dio;
  final AuthRepository? _authRepository;
  String _baseUrl;

  ApiService({
    String? baseUrl,
    AuthRepository? authRepository,
  })  : _baseUrl = baseUrl ?? AppConstants.defaultApiUrl,
        _authRepository = authRepository {
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: AppConstants.apiTimeout,
      receiveTimeout: AppConstants.apiTimeout,
      headers: {
        'Accept': 'application/json',
      },
    ));

    // Add auth interceptor
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Add auth token if available
        final token = await _authRepository?.getAccessToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        // Handle 401 errors - try to refresh token
        final authRepo = _authRepository;
        if (error.response?.statusCode == 401 && authRepo != null) {
          try {
            final result = await authRepo.refreshToken();
            if (result.success) {
              // Retry the request with new token
              final token = await authRepo.getAccessToken();
              error.requestOptions.headers['Authorization'] = 'Bearer $token';
              final response = await _dio.fetch(error.requestOptions);
              return handler.resolve(response);
            }
          } catch (_) {
            // Refresh failed, proceed with original error
          }
        }
        handler.next(error);
      },
    ));
  }

  /// Update base URL
  void setBaseUrl(String url) {
    _baseUrl = url;
    _dio.options.baseUrl = url;
  }

  String get baseUrl => _baseUrl;

  /// Check API health
  Future<ApiResponse<Map<String, dynamic>>> healthCheck() async {
    try {
      final response = await _dio.get('/api/v1/health');
      return ApiResponse(
        success: true,
        message: 'API is healthy',
        data: response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      return ApiResponse(
        success: false,
        message: e.message ?? 'Connection failed',
      );
    }
  }

  /// Get available styles
  Future<ApiResponse<List<StyleModel>>> getStyles() async {
    try {
      final response = await _dio.get('/api/v1/styles');
      final data = response.data as Map<String, dynamic>;
      final styles = (data['styles'] as List)
          .map((s) => StyleModel.fromJson(s as Map<String, dynamic>))
          .toList();
      return ApiResponse(
        success: true,
        message: 'Styles loaded',
        data: styles,
      );
    } on DioException catch (e) {
      return ApiResponse(
        success: false,
        message: e.message ?? 'Failed to load styles',
        data: StyleModel.defaults,
      );
    }
  }

  /// Convert image to line art (authenticated endpoint with credits)
  Future<ApiResponse<ConvertResult>> convertImageWithCredits({
    required File imageFile,
    required String style,
    int complexity = 50,
    int outputSize = 512,
    bool invert = false,
    bool useAi = true,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.path.split('/').last,
        ),
        'style': style,
        'complexity': complexity,
        'output_size': outputSize,
        'invert': invert,
        'use_ai': useAi,
      });

      final response = await _dio.post(
        '/api/v1/generation/lineart',
        data: formData,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
        ),
      );

      final data = response.data['data'] as Map<String, dynamic>;
      final imageBase64 = data['image_base64'] as String;
      final imageBytes = _base64ToBytes(imageBase64);

      return ApiResponse(
        success: true,
        message: 'Image converted successfully',
        data: ConvertResult(
          imageBytes: imageBytes,
          styleUsed: data['style_used'] ?? style,
          processingTime: (data['processing_time'] ?? 0.0).toDouble(),
          creditsUsed: data['credits_used'] as int?,
          creditsRemaining: data['credits_remaining'] as int?,
        ),
      );
    } on DioException catch (e) {
      return _handleError(e, 'Conversion failed');
    }
  }

  /// Convert image to line art (legacy unauthenticated endpoint)
  Future<ApiResponse<ConvertResult>> convertImage({
    required File imageFile,
    required String style,
    int complexity = 50,
    int outputSize = 512,
    bool invert = false,
    bool useAi = false,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.path.split('/').last,
        ),
        'style': style,
        'complexity': complexity,
        'output_size': outputSize,
        'invert': invert,
        'use_ai': useAi,
      });

      final response = await _dio.post(
        '/api/v1/convert',
        data: formData,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
        ),
      );

      final data = response.data as Map<String, dynamic>;

      if (data['success'] != true) {
        return ApiResponse(
          success: false,
          message: data['message'] ?? 'Conversion failed',
        );
      }

      final imageBase64 = data['image_base64'] as String;
      final imageBytes = _base64ToBytes(imageBase64);

      return ApiResponse(
        success: true,
        message: 'Image converted successfully',
        data: ConvertResult(
          imageBytes: imageBytes,
          styleUsed: data['style_used'] ?? style,
          processingTime: (data['processing_time'] ?? 0.0).toDouble(),
        ),
      );
    } on DioException catch (e) {
      return ApiResponse(
        success: false,
        message: e.message ?? 'Conversion failed',
      );
    }
  }

  /// Generate color-by-number (authenticated endpoint with credits)
  Future<ApiResponse<ColorByNumberResult>> generateColorByNumberWithCredits({
    required File imageFile,
    int numColors = 12,
    int outputSize = 512,
    bool showNumbers = true,
    int minRegionSize = 100,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.path.split('/').last,
        ),
        'num_colors': numColors,
        'output_size': outputSize,
        'show_numbers': showNumbers,
        'min_region_size': minRegionSize,
      });

      final response = await _dio.post(
        '/api/v1/generation/color-by-number',
        data: formData,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
        ),
      );

      final data = response.data['data'] as Map<String, dynamic>;
      final outlineBase64 = data['outline_base64'] as String;
      final numberedBase64 = data['numbered_base64'] as String;
      final paletteData = data['palette'] as List;

      return ApiResponse(
        success: true,
        message: 'Color-by-number generated successfully',
        data: ColorByNumberResult(
          outlineBytes: _base64ToBytes(outlineBase64),
          numberedBytes: _base64ToBytes(numberedBase64),
          palette: paletteData
              .map((p) => ColorRegionModel.fromJson(p as Map<String, dynamic>))
              .toList(),
          processingTime: (data['processing_time'] ?? 0.0).toDouble(),
          creditsUsed: data['credits_used'] as int?,
          creditsRemaining: data['credits_remaining'] as int?,
        ),
      );
    } on DioException catch (e) {
      return _handleError(e, 'Generation failed');
    }
  }

  /// Generate color-by-number (legacy unauthenticated endpoint)
  Future<ApiResponse<ColorByNumberResult>> generateColorByNumber({
    required File imageFile,
    int numColors = 12,
    int outputSize = 512,
    bool showNumbers = true,
    int minRegionSize = 100,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.path.split('/').last,
        ),
        'num_colors': numColors,
        'output_size': outputSize,
        'show_numbers': showNumbers,
        'min_region_size': minRegionSize,
      });

      final response = await _dio.post(
        '/api/v1/color-by-number',
        data: formData,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
        ),
      );

      final data = response.data as Map<String, dynamic>;

      if (data['success'] != true) {
        return ApiResponse(
          success: false,
          message: data['message'] ?? 'Generation failed',
        );
      }

      final outlineBase64 = data['outline_base64'] as String;
      final numberedBase64 = data['numbered_base64'] as String;
      final paletteData = data['palette'] as List;

      return ApiResponse(
        success: true,
        message: 'Color-by-number generated successfully',
        data: ColorByNumberResult(
          outlineBytes: _base64ToBytes(outlineBase64),
          numberedBytes: _base64ToBytes(numberedBase64),
          palette: paletteData
              .map((p) => ColorRegionModel.fromJson(p as Map<String, dynamic>))
              .toList(),
          processingTime: (data['processing_time'] ?? 0.0).toDouble(),
        ),
      );
    } on DioException catch (e) {
      return ApiResponse(
        success: false,
        message: e.message ?? 'Generation failed',
      );
    }
  }

  /// Get user credits
  Future<ApiResponse<Map<String, dynamic>>> getCredits() async {
    try {
      final response = await _dio.get('/api/v1/billing/credits');
      final data = response.data['data'] as Map<String, dynamic>;
      return ApiResponse(
        success: true,
        message: 'Credits loaded',
        data: data,
      );
    } on DioException catch (e) {
      return _handleError(e, 'Failed to load credits');
    }
  }

  /// Claim daily bonus
  Future<ApiResponse<Map<String, dynamic>>> claimDailyBonus() async {
    try {
      final response = await _dio.post('/api/v1/users/me/daily-bonus');
      final data = response.data['data'] as Map<String, dynamic>;
      return ApiResponse(
        success: true,
        message: 'Daily bonus claimed',
        data: data,
      );
    } on DioException catch (e) {
      return _handleError(e, 'Failed to claim bonus');
    }
  }

  /// Get subscription plans
  Future<ApiResponse<List<dynamic>>> getPlans() async {
    try {
      final response = await _dio.get('/api/v1/billing/plans');
      final data = response.data['data'] as Map<String, dynamic>;
      return ApiResponse(
        success: true,
        message: 'Plans loaded',
        data: data['plans'] as List,
      );
    } on DioException catch (e) {
      return _handleError(e, 'Failed to load plans');
    }
  }

  /// Get credit packs
  Future<ApiResponse<List<dynamic>>> getCreditPacks() async {
    try {
      final response = await _dio.get('/api/v1/billing/credit-packs');
      final data = response.data['data'] as Map<String, dynamic>;
      return ApiResponse(
        success: true,
        message: 'Credit packs loaded',
        data: data['packs'] as List,
      );
    } on DioException catch (e) {
      return _handleError(e, 'Failed to load credit packs');
    }
  }

  /// Load AI models on server
  Future<ApiResponse<void>> loadModels() async {
    try {
      final response = await _dio.post(
        '/api/v1/load-models',
        options: Options(
          receiveTimeout: const Duration(minutes: 10),
        ),
      );
      final data = response.data as Map<String, dynamic>;
      return ApiResponse(
        success: data['success'] ?? false,
        message: data['message'] ?? 'Models loading',
      );
    } on DioException catch (e) {
      return ApiResponse(
        success: false,
        message: e.message ?? 'Failed to load models',
      );
    }
  }

  ApiResponse<T> _handleError<T>(DioException e, String defaultMessage) {
    String errorCode;
    String message;

    if (e.response?.data != null && e.response!.data is Map<String, dynamic>) {
      final errorData = e.response!.data['error'] as Map<String, dynamic>?;
      errorCode = errorData?['code'] as String? ?? 'UNKNOWN';
      message = errorData?['message'] as String? ?? defaultMessage;
    } else {
      errorCode = 'NETWORK_ERROR';
      message = e.message ?? defaultMessage;
    }

    return ApiResponse(
      success: false,
      message: message,
      errorCode: errorCode,
    );
  }

  Uint8List _base64ToBytes(String base64String) {
    return base64Decode(base64String);
  }
}

/// Provider for API service
final apiServiceProvider = Provider<ApiService>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return ApiService(authRepository: authRepository);
});
