import 'package:flutter/material.dart';
import 'package:watersort/core/rewards/coin_service.dart';

class RetroactiveRewardModal extends StatefulWidget {
  const RetroactiveRewardModal({
    super.key,
    required this.completedLevels,
    required this.rewardCoins,
    this.onClaimed,
  });

  final int completedLevels;
  final int rewardCoins;
  final ValueChanged<int>? onClaimed;

  @override
  State<RetroactiveRewardModal> createState() => _RetroactiveRewardModalState();
}

class _RetroactiveRewardModalState extends State<RetroactiveRewardModal> {
  bool _claiming = false;

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    final granted = await CoinService.instance.claimRetroactiveLevelCoins(widget.completedLevels);
    if (!mounted) return;
    Navigator.pop(context);
    widget.onClaimed?.call(granted);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF191520),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: const Color(0xFFFFC857).withValues(alpha: 0.65)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.military_tech_rounded, size: 48, color: Color(0xFFFFC857)),
            const SizedBox(height: 8),
            const Text(
              'WELCOME BACK REWARD',
              style: TextStyle(fontFamily: 'BebasNeue', fontSize: 25, color: Color(0xFFFFE08A)),
            ),
            const SizedBox(height: 6),
            Text(
              'You completed up to Level ${widget.completedLevels}. Claim all coins earned so far!',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _claiming ? null : _claim,
                icon: const Icon(Icons.monetization_on_rounded),
                label: Text(_claiming ? 'CLAIMING...' : 'CLAIM +${widget.rewardCoins} COINS'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
