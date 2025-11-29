import 'package:flutter/material.dart';

class StampBar extends StatelessWidget {
  final int count;
  final int threshold;
  const StampBar({super.key, required this.count, required this.threshold});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: List.generate(threshold, (i) {
        final filled = i < count;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 42, height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? Theme.of(context).colorScheme.primary : Colors.transparent,
            border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
          ),
          child: filled
              ? const Icon(Icons.check, size: 24, color: Colors.white)
              : const SizedBox.shrink(),
        );
      }),
    );
  }
}
