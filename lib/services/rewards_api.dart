// lib/services/rewards_api.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Jeden wpis nagrody pobierany z backendu.
class RewardItem {
  final String id;
  final String description;
  final String status; // "active" lub "used"
  final DateTime? createdAt;
  final DateTime? redeemedAt;
  final DateTime? usedAt;

  RewardItem({
    required this.id,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.redeemedAt,
    required this.usedAt,
  });

  bool get isUsed => status == 'used';
  bool get isActive => !isUsed;

  factory RewardItem.fromJson(Map<String, dynamic> json) {
    DateTime? parseDt(dynamic v) {
      if (v == null) return null;
      if (v is String) return DateTime.tryParse(v);
      return null;
    }

    return RewardItem(
      id: json['id']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      createdAt: parseDt(json['createdAt']),
      redeemedAt: parseDt(json['redeemedAt']),
      usedAt: parseDt(json['usedAt']),
    );
  }
}

class RewardsApi {
  static const String _baseUrl = 'https://pieczatki-backend.vercel.app';

  /// Lista nagród dla danego userId – GET /api/rewards/listForUser?userId=...
  static Future<List<RewardItem>> listForUser(String userId) async {
    final uri =
        Uri.parse('$_baseUrl/api/rewards/listForUser?userId=$userId');

    http.Response resp;
    try {
      resp = await http.get(uri).timeout(const Duration(seconds: 10));
    } catch (e) {
      throw Exception(
          'http-error: network: Nie udało się połączyć z serwerem: $e');
    }

    if (resp.statusCode != 200) {
      throw Exception(
          'http-error: ${resp.statusCode} ${resp.reasonPhrase ?? ''}  body=${resp.body}');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(resp.body);
    } catch (e) {
      throw Exception('invalid-response: root is not valid JSON');
    }

    if (decoded is! List) {
      throw Exception('invalid-response: root is not a list');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map((m) => RewardItem.fromJson(m))
        .toList();
  }
}
