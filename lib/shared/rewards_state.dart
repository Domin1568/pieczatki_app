// lib/shared/rewards_state.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'user_state.dart';
import '../services/rewards_api.dart';

/// Provider Future<List<RewardItem>> – lista nagród zalogowanej klientki.
final rewardsProvider =
    FutureProvider.autoDispose<List<RewardItem>>((ref) async {
  final userId = ref.watch(userIdProvider);

  if (userId == null || userId.isEmpty) {
    // Brak ustawionego userId => brak nagród
    return <RewardItem>[];
  }

  // Pobieramy z backendu
  final list = await RewardsApi.listForUser(userId);
  return list;
});
