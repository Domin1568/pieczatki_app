import 'dart:convert';
import 'package:http/http.dart' as http;

class EarnResult {
  final int newStampCount;
  final int threshold;
  final bool rewardUnlocked;

  EarnResult({
    required this.newStampCount,
    required this.threshold,
    required this.rewardUnlocked,
  });

  factory EarnResult.fromJson(Map<String, dynamic> json) {
    return EarnResult(
      newStampCount: json['newStampCount'] as int,
      threshold: json['threshold'] as int,
      rewardUnlocked: json['rewardUnlocked'] as bool,
    );
  }
}

class EarnException implements Exception {
  final String code;
  final String message;
  EarnException(this.code, this.message);

  @override
  String toString() => 'EarnException($code, $message)';
}

/// Model pojedynczej nagrody
class RewardItem {
  final String id;
  final String description;
  final bool used;
  final DateTime grantedAt;
  final DateTime? usedAt;

  RewardItem({
    required this.id,
    required this.description,
    required this.used,
    required this.grantedAt,
    this.usedAt,
  });

  factory RewardItem.fromJson(Map<String, dynamic> json) {
    // backend zwraca daty jako ISO stringi
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.fromMillisecondsSinceEpoch(0);
      if (value is String) return DateTime.parse(value);
      throw const FormatException('Invalid date format');
    }

    DateTime? parseDateNullable(dynamic value) {
      if (value == null) return null;
      if (value is String && value.isEmpty) return null;
      if (value is String) return DateTime.parse(value);
      return null;
    }

    return RewardItem(
      id: json['id'] as String,
      description: json['description'] as String? ?? '',
      used: (json['status'] == 'used') || (json['used'] == true),
      grantedAt: parseDate(json['createdAt']),
      usedAt: parseDateNullable(json['usedAt']),
    );
  }
}

class StampsApi {
  static const String _baseUrl =
      'https://pieczatki-backend.vercel.app'; // Twój backend

  /// 🔹 Nabijanie pieczątki – POST /api/earn
  static Future<EarnResult> earnStamp({
    required String token,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/earn');

    http.Response response;

    try {
      response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'token': token,
              'userId': userId,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      throw EarnException(
        'network',
        'Brak połączenia z serwerem. Sprawdź internet i spróbuj ponownie.',
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      } else {
        throw const FormatException('JSON is not an object');
      }
    } catch (_) {
      throw EarnException(
        'invalid-response',
        'Serwer zwrócił nieoczekiwaną odpowiedź. Spróbuj ponownie później.',
      );
    }

    if (response.statusCode == 200) {
      return EarnResult.fromJson(body);
    }

    switch (response.statusCode) {
      case 404:
        throw EarnException(
          'not-found',
          'Niepoprawny lub nieznany kod.',
        );
      case 409:
        throw EarnException(
          'already-used',
          'Ten kod został już użyty.',
        );
      case 410:
        throw EarnException(
          'expired',
          'Ten kod wygasł. Poproś o nowy.',
        );
      case 400:
        throw EarnException(
          'bad-request',
          body['error']?.toString() ?? 'Błąd żądania.',
        );
      default:
        throw EarnException(
          'internal',
          'Wystąpił nieoczekiwany błąd (kod ${response.statusCode}). '
          'Spróbuj ponownie później.',
        );
    }
  }

  /// 🔹 Odbiór nagrody – POST /api/redeem
  static Future<EarnResult> redeemReward({
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/redeem');

    http.Response response;

    try {
      response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'userId': userId}),
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      throw EarnException(
        'network',
        'Brak połączenia z serwerem. Sprawdź internet i spróbuj ponownie.',
      );
    }

    // ✅ 1. Sukces – kod 200
    if (response.statusCode == 200) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final newStampCount = decoded['newStampCount'] as int? ?? 0;
          final threshold = decoded['threshold'] as int? ?? 5;
          final rewardUnlocked = decoded['rewardUnlocked'] as bool? ?? true;
          return EarnResult(
            newStampCount: newStampCount,
            threshold: threshold,
            rewardUnlocked: rewardUnlocked,
          );
        }
      } catch (_) {
        // body nie jest JSON-em – fallback
      }

      // Fallback: wiemy, że nagroda została przyznana, więc lokalnie
      // zerujemy stan pieczątek.
      return EarnResult(
        newStampCount: 0,
        threshold: 5,
        rewardUnlocked: true,
      );
    }

    // ✅ 2. Dla błędów – próbujemy odczytać JSON, ale nie wymagamy go
    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {
      // ignorujemy
    }

    if (response.statusCode == 400 &&
        (body?['error']?.toString() == 'not-enough-stamps')) {
      throw EarnException(
        'not-enough-stamps',
        'Masz za mało pieczątek, aby odebrać nagrodę.',
      );
    }

    if (response.statusCode == 400) {
      throw EarnException(
        'bad-request',
        body?['error']?.toString() ?? 'Błąd żądania.',
      );
    }

    throw EarnException(
      'internal',
      'Wystąpił nieoczekiwanie błąd (kod ${response.statusCode}). '
      'Spróbuj ponownie później.',
    );
  }

  /// 🔹 Lista aktywnych nagród danej klientki – GET /api/rewards/user?userId=...
  static Future<List<RewardItem>> fetchUserRewards({
    required String userId,
  }) async {
    final uri =
        Uri.parse('$_baseUrl/api/rewards/user').replace(queryParameters: {
      'userId': userId,
    });

    http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 10));
    } catch (e) {
      throw EarnException(
        'network',
        'Brak połączenia z serwerem. Sprawdź internet i spróbuj ponownie.',
      );
    }

    if (response.statusCode != 200) {
      throw EarnException(
        'internal',
        'Nie udało się pobrać nagród (kod ${response.statusCode}).',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw EarnException(
        'invalid-response',
        'Serwer zwrócił nieoczekiwaną odpowiedź. Spróbuj ponownie później.',
      );
    }

    if (decoded is! List) {
      throw EarnException(
        'invalid-response',
        'Serwer zwrócił nieoczekiwaną odpowiedź. Spróbuj ponownie później.',
      );
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map((e) => RewardItem.fromJson(e))
        .toList();
  }

  /// 🔹 Oznaczenie nagrody jako wykorzystanej – POST /api/rewards/use
  static Future<void> markRewardUsed({
    required String rewardId,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/rewards/use');

    http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'rewardId': rewardId}),
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      throw EarnException(
        'network',
        'Brak połączenia z serwerem. Sprawdź internet i spróbuj ponownie.',
      );
    }

    if (response.statusCode != 200) {
      throw EarnException(
        'internal',
        'Nie udało się oznaczyć nagrody jako wykorzystanej '
        '(kod ${response.statusCode}).',
      );
    }
  }
}
