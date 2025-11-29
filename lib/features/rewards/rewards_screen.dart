// lib/features/rewards/rewards_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/rewards_state.dart';
import '../../services/rewards_api.dart';

class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.$y, $hh:$mm';
  }

  Widget _statusChip(RewardItem r) {
    final active = r.isActive;
    final color = active ? Colors.greenAccent : Colors.grey;
    final text = active ? 'Aktywna' : 'Wykorzystana';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncRewards = ref.watch(rewardsProvider);

    const accentSoft = Color(0xFFFB7185);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Twoje nagrody'),
      ),
      body: asyncRewards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'Nie udało się pobrać nagród.\n'
              '${error.toString()}',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (rewards) {
          if (rewards.isEmpty) {
            return const Center(
              child: Text(
                'Nie masz jeszcze żadnych nagród.\n'
                'Zbieraj łapki Diablo w salonie 🐾',
                textAlign: TextAlign.center,
              ),
            );
          }

          // Sortujemy od najnowszej, z obsługą nulli
          final sorted = [...rewards]
  	..sort((a, b) {
    	final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    	final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    	return db.compareTo(da); // od najnowszej
 	 });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final r = sorted[index];
              final isUsed = r.isUsed;

              return Card(
                color: const Color(0xFF020617),
                shape: RoundedRectangleBorder(
                  borderRadius: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ).borderRadius,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Icon(
                    isUsed ? Icons.check_circle : Icons.card_giftcard,
                    color: isUsed ? Colors.greenAccent : accentSoft,
                  ),
                  title: Text(
                    r.description,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _statusChip(r),
                        const SizedBox(height: 4),
                        Text(
                          'Przyznano: ${_formatDate(r.createdAt)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade300,
                          ),
                        ),
                        if (isUsed)
                          Text(
                            'Wykorzystano: ${_formatDate(r.usedAt)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade400,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
