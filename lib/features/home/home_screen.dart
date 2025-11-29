import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/stamp_state.dart';
import '../../shared/user_state.dart';
import '../../services/stamps_api.dart';
import '../scan/scan_screen.dart';
import '../user/user_setup_screen.dart';
import '../rewards/reward_animation_screen.dart';
import '../rewards/rewards_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stamps = ref.watch(stampProvider);
    final userId = ref.watch(userIdProvider);
    final canRedeem = stamps >= kThreshold;

    const accent = Color(0xFFE11D48);
    const accentSoft = Color(0xFFFB7185);

    Future<void> handleRedeem() async {
      final currentUserId = ref.read(userIdProvider);
      if (currentUserId == null || currentUserId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Najpierw ustaw swój nick / numer w aplikacji.'),
          ),
        );
        return;
      }

      try {
        // 1) backend: odebranie nagrody + reset stanu na serwerze
        final result = await StampsApi.redeemReward(userId: currentUserId);

        // 2) aktualizacja lokalnego licznika (to samo co po earn)
        await ref
            .read(stampProvider.notifier)
            .updateFromBackend(result.newStampCount, result.threshold);

        // 3) animacja prezentu + przejście do ekranu nagród
        if (!context.mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const RewardAnimationScreen(
              rewardDescription: '-5% na całą usługę',
            ),
          ),
        );
      } on EarnException catch (e) {
        // Ładne komunikaty z backendu (np. not-enough-stamps)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      } catch (_) {
        // Totalny fallback, gdyby coś poszło bardzo źle
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Coś poszło nie tak. Spróbuj ponownie.'),
          ),
        );
      }
    }

    void openUserSetup() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const UserSetupScreen(),
        ),
      );
    }

    void openRewards() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const RewardsScreen(),
        ),
      );
    }

    final stampsLeft = (kThreshold - stamps).clamp(0, kThreshold);
    final progress = (stamps / kThreshold).clamp(0.0, 1.0);

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Karta klientki'),
        actions: [
          IconButton(
            onPressed: openRewards,
            icon: const Icon(Icons.card_giftcard_outlined),
            tooltip: 'Moje nagrody',
          ),
          IconButton(
            onPressed: openUserSetup,
            icon: const Icon(Icons.person_outline),
            tooltip: 'Ustaw dane',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Górny pasek z logo/łapką i powitaniem
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [accent, accentSoft],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withOpacity(0.4),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.pets,
                        size: 24,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Diablo Nails Kraków',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        userId == null
                            ? 'Twoja karta lojalnościowa'
                            : 'Witaj, $userId ✨',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Karta z łapkami Diablo
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF020617),
                      Color(0xFF111827),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(color: const Color(0xFF1F2937)),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black54,
                      blurRadius: 20,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Twoja karta klientki',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Masz $stamps / $kThreshold łapek Diablo',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade300,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Pasek postępu
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFF020617),
                          border: Border.all(
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress <= 0 ? 0.06 : progress,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [accent, accentSoft],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Łapki 1..5
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(kThreshold, (index) {
                        final filled = index < stamps;
                        return Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: filled
                                    ? accent.withOpacity(0.15)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: filled
                                      ? accentSoft
                                      : Colors.grey.shade700,
                                  width: 1.3,
                                ),
                              ),
                              child: Icon(
                                Icons.pets,
                                size: 22,
                                color: filled
                                    ? accentSoft
                                    : Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),

                    const SizedBox(height: 16),

                    // Tekst: ile brakuje / pełna karta
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (stampsLeft > 0)
                          Text(
                            'Do nagrody brakuje $stampsLeft łapek Diablo 🐾',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade400,
                            ),
                          )
                        else
                          Text(
                            'Masz pełną kartę! Diablo jest dumny 🎁',
                            style: TextStyle(
                              fontSize: 12,
                              color: accentSoft,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        const Icon(
                          Icons.favorite,
                          size: 16,
                          color: Colors.pinkAccent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Przycisk: skanowanie kodu
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Zeskanuj kod z salonu'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    shadowColor: accentSoft.withOpacity(0.6),
                    elevation: 8,
                  ),
                  onPressed: userId == null
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Najpierw ustaw swój nick / numer w aplikacji.',
                              ),
                            ),
                          );
                          openUserSetup();
                        }
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ScanScreen(),
                            ),
                          );
                        },
                ),
              ),

              const SizedBox(height: 12),

              // Przycisk: odbierz nagrodę lub tekst zachęcający
              if (canRedeem)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.card_giftcard),
                    label: const Text('Odbierz nagrodę'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: accentSoft),
                      foregroundColor: accentSoft,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: userId == null ? openUserSetup : handleRedeem,
                  ),
                )
              else
                Center(
                  child: Text(
                    'Zbieraj łapki Diablo w salonie,\n'
                    'a po uzbieraniu pełnej karty odbierz prezent ✨',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade400,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
