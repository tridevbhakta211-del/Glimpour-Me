import 'package:flutter/material.dart';
import 'package:watersort/core/rewards/coin_service.dart';

class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key, this.badgeKey});
  final GlobalKey? badgeKey;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CoinService.instance,
      builder: (_, __) {
        final s = CoinService.instance.snapshot;
        return Container(
          key: badgeKey,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF241D12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFFFC857)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.monetization_on_rounded, size: 16, color: Color(0xFFFFC857)),
            const SizedBox(width: 4),
            Text('${s.balance}', style: const TextStyle(fontFamily: 'BebasNeue', fontSize: 15, color: Color(0xFFFFE38E))),
          ]),
        );
      },
    );
  }
}
