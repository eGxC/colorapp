import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/services/services.dart';

String _defaultApiUrl() {
  if (kIsWeb) {
    return AppConstants.defaultApiUrl;
  }
  if (Platform.isAndroid) {
    return 'http://10.0.2.2:8001';
  }
  if (Platform.isIOS) {
    return 'http://127.0.0.1:8001';
  }
  return AppConstants.defaultApiUrl;
}

/// Settings state
class SettingsState {
  final String apiUrl;
  final String defaultStyle;
  final int outputSize;
  final int complexity;
  final bool isApiConnected;
  final bool isCheckingApi;

  const SettingsState({
    required this.apiUrl,
    this.defaultStyle = 'simple',
    this.outputSize = AppConstants.defaultOutputSize,
    this.complexity = AppConstants.defaultComplexity,
    this.isApiConnected = false,
    this.isCheckingApi = false,
  });

  SettingsState copyWith({
    String? apiUrl,
    String? defaultStyle,
    int? outputSize,
    int? complexity,
    bool? isApiConnected,
    bool? isCheckingApi,
  }) {
    return SettingsState(
      apiUrl: apiUrl ?? this.apiUrl,
      defaultStyle: defaultStyle ?? this.defaultStyle,
      outputSize: outputSize ?? this.outputSize,
      complexity: complexity ?? this.complexity,
      isApiConnected: isApiConnected ?? this.isApiConnected,
      isCheckingApi: isCheckingApi ?? this.isCheckingApi,
    );
  }
}

/// Settings notifier
class SettingsNotifier extends StateNotifier<SettingsState> {
  final ApiService _apiService;
  SharedPreferences? _prefs;

  SettingsNotifier(this._apiService) : super(SettingsState(apiUrl: _defaultApiUrl())) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    _prefs = await SharedPreferences.getInstance();

    final apiUrl = _prefs?.getString(StorageKeys.apiUrl) ?? _defaultApiUrl();
    final defaultStyle = _prefs?.getString(StorageKeys.defaultStyle) ?? 'simple';
    final outputSize = _prefs?.getInt(StorageKeys.outputSize) ?? AppConstants.defaultOutputSize;
    final complexity = _prefs?.getInt(StorageKeys.complexity) ?? AppConstants.defaultComplexity;

    _apiService.setBaseUrl(apiUrl);

    state = state.copyWith(
      apiUrl: apiUrl,
      defaultStyle: defaultStyle,
      outputSize: outputSize,
      complexity: complexity,
    );

    await checkApiConnection();
  }

  Future<void> setApiUrl(String url) async {
    state = state.copyWith(apiUrl: url);
    _apiService.setBaseUrl(url);
    await _prefs?.setString(StorageKeys.apiUrl, url);
    await checkApiConnection();
  }

  Future<void> setDefaultStyle(String style) async {
    state = state.copyWith(defaultStyle: style);
    await _prefs?.setString(StorageKeys.defaultStyle, style);
  }

  Future<void> setOutputSize(int size) async {
    state = state.copyWith(outputSize: size);
    await _prefs?.setInt(StorageKeys.outputSize, size);
  }

  Future<void> setComplexity(int complexity) async {
    state = state.copyWith(complexity: complexity);
    await _prefs?.setInt(StorageKeys.complexity, complexity);
  }

  Future<void> checkApiConnection() async {
    state = state.copyWith(isCheckingApi: true);
    final result = await _apiService.healthCheck();
    state = state.copyWith(
      isApiConnected: result.success,
      isCheckingApi: false,
    );
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return SettingsNotifier(apiService);
});
