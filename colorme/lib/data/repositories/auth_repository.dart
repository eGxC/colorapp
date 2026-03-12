import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';
import '../../core/constants/app_constants.dart';

/// Authentication repository for handling auth operations.
class AuthRepository {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userKey = 'user_data';

  AuthRepository({
    required Dio dio,
    FlutterSecureStorage? secureStorage,
  })  : _dio = dio,
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  /// Register a new user.
  Future<AuthResult> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final response = await _dio.post(
        '/api/v1/auth/register',
        data: {
          'email': email,
          'password': password,
          'display_name': displayName,
        },
      );

      final data = response.data['data'] as Map<String, dynamic>;
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      final tokens = AuthTokens.fromJson(data);

      await _saveTokens(tokens);
      await _saveUser(user);

      return AuthResult.success(user: user, tokens: tokens);
    } on DioException catch (e) {
      return AuthResult.failure(_extractErrorMessage(e));
    } catch (e) {
      return AuthResult.failure('Registration failed: $e');
    }
  }

  /// Login with email and password.
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '/api/v1/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      final data = response.data['data'] as Map<String, dynamic>;
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      final tokens = AuthTokens.fromJson(data);

      await _saveTokens(tokens);
      await _saveUser(user);

      return AuthResult.success(user: user, tokens: tokens);
    } on DioException catch (e) {
      return AuthResult.failure(_extractErrorMessage(e));
    } catch (e) {
      return AuthResult.failure('Login failed: $e');
    }
  }

  /// Refresh access token.
  Future<AuthResult> refreshToken() async {
    try {
      final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
      if (refreshToken == null) {
        return AuthResult.failure('No refresh token');
      }

      final response = await _dio.post(
        '/api/v1/auth/refresh',
        data: {'refresh_token': refreshToken},
      );

      final data = response.data['data'] as Map<String, dynamic>;
      final tokens = AuthTokens.fromJson(data);

      await _saveTokens(tokens);

      final savedUser = await getSavedUser();
      return AuthResult.success(user: savedUser, tokens: tokens);
    } on DioException catch (e) {
      // If refresh fails, clear auth state
      await logout();
      return AuthResult.failure(_extractErrorMessage(e));
    } catch (e) {
      await logout();
      return AuthResult.failure('Token refresh failed: $e');
    }
  }

  /// Logout and clear stored credentials.
  Future<void> logout() async {
    try {
      final accessToken = await _secureStorage.read(key: _accessTokenKey);
      if (accessToken != null) {
        await _dio.post(
          '/api/v1/auth/logout',
          options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
        );
      }
    } catch (_) {
      // Ignore errors during logout
    } finally {
      await _clearStorage();
    }
  }

  /// Get current user from API.
  Future<UserModel?> getCurrentUser() async {
    try {
      final accessToken = await _secureStorage.read(key: _accessTokenKey);
      if (accessToken == null) return null;

      final response = await _dio.get(
        '/api/v1/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );

      final data = response.data['data'] as Map<String, dynamic>;
      final user = UserModel.fromJson(data);
      await _saveUser(user);
      return user;
    } catch (e) {
      return null;
    }
  }

  /// Get saved user from local storage.
  Future<UserModel?> getSavedUser() async {
    try {
      final userData = await _secureStorage.read(key: _userKey);
      if (userData == null) return null;
      return UserModel.fromJson(jsonDecode(userData) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Get saved tokens.
  Future<AuthTokens?> getSavedTokens() async {
    try {
      final accessToken = await _secureStorage.read(key: _accessTokenKey);
      final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
      if (accessToken == null || refreshToken == null) return null;

      return AuthTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresAt: DateTime.now().add(const Duration(hours: 1)), // Estimate
      );
    } catch (_) {
      return null;
    }
  }

  /// Check if user is logged in.
  Future<bool> isLoggedIn() async {
    final tokens = await getSavedTokens();
    return tokens != null;
  }

  /// Get access token for API requests.
  Future<String?> getAccessToken() async {
    return _secureStorage.read(key: _accessTokenKey);
  }

  Future<void> _saveTokens(AuthTokens tokens) async {
    await _secureStorage.write(key: _accessTokenKey, value: tokens.accessToken);
    await _secureStorage.write(
        key: _refreshTokenKey, value: tokens.refreshToken);
  }

  Future<void> _saveUser(UserModel user) async {
    await _secureStorage.write(key: _userKey, value: jsonEncode(user.toJson()));
  }

  Future<void> _clearStorage() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    await _secureStorage.delete(key: _userKey);
  }

  String _extractErrorMessage(DioException e) {
    if (e.response?.data != null) {
      final data = e.response!.data;
      if (data is Map<String, dynamic>) {
        return data['error']?['message'] ?? data['detail'] ?? e.message ?? 'Unknown error';
      }
    }
    return e.message ?? 'Network error';
  }
}

/// Result of authentication operations.
class AuthResult {
  final bool success;
  final UserModel? user;
  final AuthTokens? tokens;
  final String? errorMessage;

  const AuthResult._({
    required this.success,
    this.user,
    this.tokens,
    this.errorMessage,
  });

  factory AuthResult.success({
    UserModel? user,
    AuthTokens? tokens,
  }) {
    return AuthResult._(
      success: true,
      user: user,
      tokens: tokens,
    );
  }

  factory AuthResult.failure(String message) {
    return AuthResult._(
      success: false,
      errorMessage: message,
    );
  }
}

/// Provider for auth repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.defaultApiUrl,
    connectTimeout: AppConstants.apiTimeout,
    receiveTimeout: AppConstants.apiTimeout,
    headers: {'Accept': 'application/json'},
  ));
  return AuthRepository(dio: dio);
});
