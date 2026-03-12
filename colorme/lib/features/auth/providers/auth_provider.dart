import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

/// Auth state notifier for managing authentication.
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState.initial()) {
    _checkAuthStatus();
  }

  /// Check if user is already logged in.
  Future<void> _checkAuthStatus() async {
    state = const AuthState.loading();

    final isLoggedIn = await _repository.isLoggedIn();
    if (!isLoggedIn) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    // Try to get saved user first
    final savedUser = await _repository.getSavedUser();
    if (savedUser != null) {
      final tokens = await _repository.getSavedTokens();
      state = AuthState(
        status: AuthStatus.authenticated,
        user: savedUser,
        tokens: tokens,
      );
    }

    // Refresh user data in background
    _refreshUser();
  }

  Future<void> _refreshUser() async {
    try {
      final user = await _repository.getCurrentUser();
      if (user != null && mounted) {
        state = state.copyWith(user: user);
      }
    } catch (_) {
      // Ignore errors during refresh
    }
  }

  /// Register a new user.
  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AuthState.loading();

    final result = await _repository.register(
      email: email,
      password: password,
      displayName: displayName,
    );

    if (result.success) {
      state = AuthState(
        status: AuthStatus.authenticated,
        user: result.user,
        tokens: result.tokens,
      );
      return true;
    } else {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: result.errorMessage,
      );
      return false;
    }
  }

  /// Login with email and password.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = const AuthState.loading();

    final result = await _repository.login(
      email: email,
      password: password,
    );

    if (result.success) {
      state = AuthState(
        status: AuthStatus.authenticated,
        user: result.user,
        tokens: result.tokens,
      );
      return true;
    } else {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: result.errorMessage,
      );
      return false;
    }
  }

  /// Logout the current user.
  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Refresh access token.
  Future<bool> refreshToken() async {
    final result = await _repository.refreshToken();
    if (result.success) {
      state = state.copyWith(tokens: result.tokens);
      return true;
    } else {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return false;
    }
  }

  /// Update user data.
  void updateUser(UserModel user) {
    state = state.copyWith(user: user);
  }

  /// Clear error state.
  void clearError() {
    if (state.status == AuthStatus.error) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }
}

/// Provider for auth notifier.
final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});

/// Convenience providers.
final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authNotifierProvider).user;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authNotifierProvider).isAuthenticated;
});

final authStatusProvider = Provider<AuthStatus>((ref) {
  return ref.watch(authNotifierProvider).status;
});

final userCreditsProvider = Provider<int>((ref) {
  return ref.watch(authNotifierProvider).user?.credits ?? 0;
});
