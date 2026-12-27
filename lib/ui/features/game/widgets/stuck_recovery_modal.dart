import 'package:flutter/material.dart';
import 'package:watersort/core/rewards/coin_service.dart';

class StuckRecoveryModal extends StatelessWidget {
  const StuckRecoveryModal({
    super.key,
    required this.levelNumber,
    required this.onRetry,
    required this.onBuyTempTube,
  });

  final int levelNumber;
  final VoidCallback onRetry;
  final VoidCallback onBuyTempTube;

  @override
  Widget build(BuildContext context) {
    final svc = CoinService.instance;
    final snap = svc.snapshot;
    final freeRetry = svc.hasFreeRetry(levelNumber);
    final retryCost = svc.retryCostForLevel(levelNumber);
    final canAffordRetry = freeRetry || snap.balance >= retryCost;
    final canAffordTube = snap.balance >= CoinService.tempTubeCoinCost;

    return Dialog(
      backgroundColor: const Color(0xFF191520),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: const Color(0xFFFFC857).withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 46, color: Color(0xFFFFC857)),
            const SizedBox(height: 8),
            Text(
              'NO MOVES LEFT • LVL $levelNumber',
              style: const TextStyle(
                fontFamily: 'BebasNeue',
                fontSize: 24,
                letterSpacing: 1.2,
                color: Color(0xFFFFE08A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Balance: ${snap.balance} coins  •  Spent: ${snap.totalSpent}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: canAffordTube
                    ? () async {
                        final ok = await svc.buyTempTube();
                        if (!ok || !context.mounted) return;
                        Navigator.pop(context);
                        onBuyTempTube();
                      }
                    : null,
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: Text('TEMP EXTRA TUBE (-${CoinService.tempTubeCoinCost} COINS)'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: canAffordRetry
                    ? () async {
                        final ok = await svc.consumeRetryForLevel(levelNumber);
                        if (!ok || !context.mounted) return;
                        Navigator.pop(context);
                        onRetry();
                      }
                    : null,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(freeRetry ? 'RETRY LEVEL (FREE)' : 'RETRY LEVEL (-$retryCost COINS)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
