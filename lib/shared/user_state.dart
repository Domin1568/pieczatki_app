import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserIdNotifier extends Notifier<String?> {
  bool _loaded = false;

  @override
  String? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('userId');
    state = value;
    _loaded = true;
  }

  Future<void> setUserId(String userId) async {
    await _load();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userId', userId);
    state = userId;
  }

  Future<void> clearUserId() async {
    await _load();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');
    state = null;
  }
}

final userIdProvider =
    NotifierProvider<UserIdNotifier, String?>(() => UserIdNotifier());
