import 'package:flutter/material.dart';
import 'package:watersort/core/rewards/coin_service.dart';
import 'package:watersort/core/rewards/generated_reward_assets.dart';

class RewardChestModal extends StatefulWidget {
  final int levelNumber;
  final int baseCoins;
  final ValueChanged<int> onClaimed;
  const RewardChestModal({super.key, required this.levelNumber, required this.baseCoins, required this.onClaimed});

  @override
  State<RewardChestModal> createState() => _RewardChestModalState();
}

class _RewardChestModalState extends State<RewardChestModal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  bool _opened = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _openChest() async {
    if (_opened) return;
    setState(() => _opened = true);
    await _c.forward();
    await CoinService.instance.recordChestOpened();
  }

  @override
  Widget build(BuildContext context) {
    final snap = CoinService.instance.snapshot;
    final bonus = (snap.chestMeter == 2 ? 65 : 25) + (snap.winStreak * 5).clamp(0, 40);
    final total = widget.baseCoins + (_opened ? bonus : 0);

    return Dialog(
      backgroundColor: const Color(0xFF191520),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'LEVEL ${widget.levelNumber} CHEST',
              style: const TextStyle(fontFamily: 'BebasNeue', fontSize: 24, color: Color(0xFFFFE08A)),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _openChest,
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) => Transform.translate(
                  offset: Offset(0, -18 * _c.value),
                  child: _opened
                      ? const Icon(Icons.lock_open_rounded, size: 76, color: Color(0xFFFFC857))
                      : Image.asset(
                          GeneratedRewardAssets.chestFullCoins,
                          width: 112,
                          height: 96,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.inventory_2_rounded,
                            size: 76,
                            color: Color(0xFFFFC857),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Total Earned: ${snap.totalEarned + total}',
              style: const TextStyle(color: Color(0xFFFFC857)),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (!_opened)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _openChest,
                      child: const Text('OPEN'),
                    ),
                  ),
                if (!_opened) const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      await CoinService.instance.awardCoins(
                        total,
                        source: _opened ? RewardSource.chestOpen : RewardSource.levelClear,
                        incMeter: true,
                      );
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      widget.onClaimed(total);
                    },
                    child: Text('CLAIM +$total'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
