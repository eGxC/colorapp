import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/services/services.dart';

/// Provider for recent creations on home screen
final recentCreationsProvider = FutureProvider<List<CreationModel>>((ref) async {
  final imageService = ref.watch(imageServiceProvider);
  return await imageService.getRecentCreations(limit: 6);
});

/// Provider for API health status
final apiHealthProvider = FutureProvider<bool>((ref) async {
  final apiService = ref.watch(apiServiceProvider);
  final result = await apiService.healthCheck();
  return result.success;
});
