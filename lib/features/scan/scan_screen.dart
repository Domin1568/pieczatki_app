import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../shared/stamp_state.dart';
import '../../shared/user_state.dart';
import '../../services/stamps_api.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  bool handled = false;

  Future<void> _onCode(String value) async {
    if (handled) return;
    handled = true;

    final token = value.trim();
    final userId = ref.read(userIdProvider);

    if (userId == null || userId.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Najpierw ustaw swój nick / numer w aplikacji.'),
        ),
      );
      handled = false;
      Navigator.pop(context);
      return;
    }

    if (token.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pusty kod QR')),
      );
      Navigator.pop(context);
      return;
    }

    try {
      final result = await StampsApi.earnStamp(
        token: token,
        userId: userId,
      );

      await ref
          .read(stampProvider.notifier)
          .updateFromBackend(result.newStampCount, result.threshold);

      String msg;
      if (result.rewardUnlocked) {
        msg = 'Brawo! Odblokowano nagrodę 🎉 '
            '(${result.newStampCount}/${result.threshold})';
      } else {
        msg =
            'Dodano łapkę Diablo (${result.newStampCount}/${result.threshold}) 🐾';
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
      Navigator.pop(context);
    } on EarnException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Coś poszło nie tak. Spróbuj ponownie.'),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFE11D48);
    const accentSoft = Color(0xFFFB7185);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zeskanuj kod z salonu'),
        backgroundColor: Colors.black.withOpacity(0.6),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Kamera w tle
          MobileScanner(
            onDetect: (capture) {
              final code = capture.barcodes.isNotEmpty
                  ? capture.barcodes.first.rawValue
                  : null;
              if (code != null) _onCode(code);
            },
          ),

          // Przyciemnienie góra/dół dla lepszej czytelności overlayu
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 140,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black87, Colors.transparent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 160,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black87],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Środkowy celownik z półprzezroczystą łapką
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                children: [
                  // ramka
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.8),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.6),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                  ),
                  // łapka Diablo w tle
                  Center(
                    child: Icon(
                      Icons.pets,
                      size: 140,
                      color: Colors.white.withOpacity(0.14),
                    ),
                  ),
                  // subtelna poświata dookoła
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: accent.withOpacity(0.35),
                        width: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tekst instrukcyjny na dole
          Positioned(
            left: 24,
            right: 24,
            bottom: 44,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'Wyceluj w kod QR z Diablo Nails',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Kiedy tylko kamera wykryje kod,\n'
                  'Diablo nabije Ci kolejną łapkę 🐾',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
