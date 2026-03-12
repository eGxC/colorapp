import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'features/home/screens/home_screen.dart';
import 'features/convert/screens/convert_screen.dart';
import 'features/convert/models/convert_request.dart';
import 'features/convert/providers/convert_provider.dart';
import 'features/gallery/screens/gallery_screen.dart';
import 'features/coloring/screens/coloring_screen.dart';
import 'features/color_by_number/screens/color_by_number_screen.dart';
import 'features/settings/screens/settings_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/providers/auth_provider.dart';

/// Router configuration
final routerProvider = Provider<GoRouter>((ref) {
  // Watch auth state for potential redirect logic
  ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: AppRoutes.home,
    // Redirect based on auth state (optional - can be enabled for auth-required apps)
    // redirect: (context, state) {
    //   final isAuthenticated = authState.isAuthenticated;
    //   final isAuthRoute = state.matchedLocation == AppRoutes.login ||
    //       state.matchedLocation == AppRoutes.register;
    //
    //   if (!isAuthenticated && !isAuthRoute) {
    //     return AppRoutes.login;
    //   }
    //   if (isAuthenticated && isAuthRoute) {
    //     return AppRoutes.home;
    //   }
    //   return null;
    // },
    routes: [
      // Auth routes
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),

      // Main app routes
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.convert,
        builder: (context, state) {
          final extra = state.extra;
          String? imagePath;
          var initialMode = ConvertMode.lineart;

          if (extra is ConvertRequest) {
            imagePath = extra.imagePath;
            initialMode = extra.mode;
          } else if (extra is String) {
            imagePath = extra;
          }

          return ConvertScreen(
            imagePath: imagePath,
            initialMode: initialMode,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.gallery,
        builder: (context, state) => const GalleryScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.coloring}/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return ColoringScreen(creationId: id);
        },
      ),
      GoRoute(
        path: '${AppRoutes.colorByNumber}/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return ColorByNumberScreen(creationId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});

/// Theme mode provider
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

/// Main app widget
class ColorMeApp extends ConsumerWidget {
  const ColorMeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
