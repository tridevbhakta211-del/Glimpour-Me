import 'package:flutter/material.dart';
import 'package:watersort/core/rewards/coin_service.dart';

typedef RewardedAdLoader = Future<bool> Function();

class AdFallbackModal extends StatefulWidget {
  const AdFallbackModal({
    super.key,
    required this.neededCoins,
    this.fallbackRewardCoins = 35,
    this.loadRewardedAd,
    this.onRewardGranted,
  });

  final int neededCoins;
  final int fallbackRewardCoins;
  final RewardedAdLoader? loadRewardedAd;
  final ValueChanged<int>? onRewardGranted;

  @override
  State<AdFallbackModal> createState() => _AdFallbackModalState();
}

class _AdFallbackModalState extends State<AdFallbackModal> {
  bool _loading = false;

  Future<void> _watchAd() async {
    if (_loading) return;
    setState(() => _loading = true);

    bool adShown = false;
    try {
      if (widget.loadRewardedAd != null) {
        adShown = await widget.loadRewardedAd!();
      }
    } catch (_) {
      adShown = false;
    }

    if (!mounted) return;

    if (adShown) {
      final granted = widget.neededCoins.clamp(25, 100);
      await CoinService.instance.awardCoins(granted, source: RewardSource.streakBonus);
      if (!mounted) return;
      Navigator.pop(context);
      widget.onRewardGranted?.call(granted);
      return;
    }

    // No ad available -> grant fallback reward + show compact "try again later" notice.
    final granted = widget.fallbackRewardCoins;
    await CoinService.instance.awardCoins(granted, source: RewardSource.streakBonus);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.pop(context);
    widget.onRewardGranted?.call(granted);

    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        content: Text('No ad available • +$granted reward granted. Try again later.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final balance = CoinService.instance.snapshot.balance;
    return Dialog(
      backgroundColor: const Color(0xFF191520),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: const Color(0xFFFFC857).withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.ondemand_video_rounded, size: 42, color: Color(0xFFFFC857)),
            const SizedBox(height: 8),
            const Text(
              'NOT ENOUGH COINS',
              style: TextStyle(fontFamily: 'BebasNeue', fontSize: 24, color: Color(0xFFFFE08A)),
            ),
            const SizedBox(height: 6),
            Text(
              'Balance: $balance  •  Need: ${widget.neededCoins}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _loading ? null : _watchAd,
                icon: _loading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.play_arrow_rounded),
                label: Text(_loading ? 'CHECKING ADS...' : 'WATCH AD FOR COINS'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loading ? null : () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showTryAgainLaterPopup(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF191520),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Try again later', style: TextStyle(color: Color(0xFFFFE08A), fontSize: 16)),
      content: const Text('Ads are unavailable right now, so your bonus reward was applied.', style: TextStyle(color: Colors.white70, fontSize: 13)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
      ],
    ),
  );
}
