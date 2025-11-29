// lib/shared/stamp_state.dart
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

const int kThreshold = 5; // tyle pieczątek = nagroda
const Duration kCooldown = Duration(seconds: 1);

// adres backendu
const String kBackendBaseUrl = 'https://pieczatki-backend.vercel.app';

enum StampResult { ok, unlocked, tooSoon }

enum RedeemResult {
  success,
  notEnough,
  error,
}

class StampNotifier extends Notifier<int> {
  DateTime? _lastEarnAt;
  bool _loaded = false;

  @override
  int build() {
    _load();
    return 0;
  }

  Future<void> _load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final cnt = prefs.getInt('count') ?? 0;
    final last = prefs.getInt('lastEarnAtMillis');
    state = cnt;
    if (last != null) {
      _lastEarnAt = DateTime.fromMillisecondsSinceEpoch(last);
    }
    _loaded = true;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('count', state);
    await prefs.setInt(
      'lastEarnAtMillis',
      (_lastEarnAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .millisecondsSinceEpoch,
    );
  }

  Future<StampResult> earn() async {
    await _load();
    final now = DateTime.now();
    if (_lastEarnAt != null && now.difference(_lastEarnAt!) < kCooldown) {
      return StampResult.tooSoon;
    }

    if (state < kThreshold) {
      state++;
    }
    _lastEarnAt = now;
    await _save();

    if (state >= kThreshold) return StampResult.unlocked;
    return StampResult.ok;
  }

  Future<void> reset() async {
    state = 0;
    _lastEarnAt = null;
    await _save();
  }

  Future<void> updateFromBackend(int newStampCount, int threshold) async {
    await _load();
    state = newStampCount;
    _lastEarnAt = DateTime.now();
    await _save();
  }

  /// Jeśli dalej używasz tej wersji odbioru nagrody (niekoniecznie,
  /// bo masz też StampsApi.redeemReward w HomeScreen), możesz ją zostawić:
  Future<RedeemResult> redeemReward({required String userId}) async {
    await _load();

    if (state < kThreshold) {
      return RedeemResult.notEnough;
    }

    try {
      final uri = Uri.parse('$kBackendBaseUrl/api/redeemReward');
      final resp = await http.post(
        uri,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': userId}),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final newStampCount = data['newStampCount'] as int? ?? 0;

        state = newStampCount;
        _lastEarnAt = DateTime.now();
        await _save();

        return RedeemResult.success;
      }

      if (resp.statusCode == 400) {
        try {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final code = data['code'] as String?;
          if (code == 'NOT_ENOUGH_STAMPS') {
            return RedeemResult.notEnough;
          }
        } catch (_) {}
      }

      return RedeemResult.error;
    } catch (_) {
      return RedeemResult.error;
    }
  }
}

final stampProvider =
    NotifierProvider<StampNotifier, int>(() => StampNotifier());
