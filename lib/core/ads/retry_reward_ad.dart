import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watersort/core/rewards/coin_service.dart';

enum RetryChoice {
  freeRetry,
  watchAd,
  spendCoins,
  cancel,
}

class RetryRewardAd {
  RetryRewardAd._();

  static const String rewardedInterstitialUnitId =
      'ca-app-pub-7396765760946610/8474057127';

  // 1-minute refresh cooldown between retries
  static const Duration cooldown = Duration(minutes: 1);
  static const int coinRetryCost = 25;

  static const String _lastRetryEpochMsKey = 'glimpour_last_retry_epoch_ms';
  static const String _retryCountPrefix = 'glimpour_retry_count_lvl_';

  static bool _sdkInitialized = false;
  static bool _isRunning = false;

  static Future<void> _ensureSdk() async {
    if (_sdkInitialized) return;
    await MobileAds.instance.initialize();
    _sdkInitialized = true;
  }

  static Future<Duration> remainingCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_lastRetryEpochMsKey) ?? 0;
    if (lastMs <= 0) return Duration.zero;
    final elapsedMs = DateTime.now().millisecondsSinceEpoch - lastMs;
    final remMs = cooldown.inMilliseconds - elapsedMs;
    return remMs > 0 ? Duration(milliseconds: remMs) : Duration.zero;
  }

  static Future<int> retryCountForLevel(int levelNumber) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_retryCountPrefix$levelNumber') ?? 0;
  }

  static Future<void> _recordRetry(int levelNumber) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt('$_retryCountPrefix$levelNumber') ?? 0;
    await prefs.setInt('$_retryCountPrefix$levelNumber', current + 1);
    await prefs.setInt(
      _lastRetryEpochMsKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  static Future<void> _showAnimatedDialog(
    BuildContext context, {
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: 'dialog',
      barrierColor: Colors.black.withValues(alpha: 0.72),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, _, __) => builder(ctx),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static Future<bool> _loadAndShowAdWithClose(BuildContext context) async {
    await _ensureSdk();

    var adShown = false;
    var rewardEarned = false;
    var closedByUser = false;
    final completer = Completer<bool>();

    RewardedInterstitialAd.load(
      adUnitId: rewardedInterstitialUnitId,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              adShown = true;
            },
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              if (!completer.isCompleted) {
                completer.complete(adShown || rewardEarned);
              }
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              if (!completer.isCompleted) completer.complete(false);
            },
          );
          ad.show(
            onUserEarnedReward: (ad, reward) {
              rewardEarned = true;
            },
          );
        },
        onAdFailedToLoad: (error) {
          if (!completer.isCompleted) completer.complete(false);
        },
      ),
    );

    BuildContext? loaderCtx;
    var loaderDismissed = false;
    if (context.mounted) {
      unawaited(
        _showAnimatedDialog(
          context,
          barrierDismissible: false,
          builder: (ctx) {
            loaderCtx = ctx;
            return AlertDialog(
              backgroundColor: const Color(0xFF141824),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFC857),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'AD',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Loading Ad...')),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close Ad',
                    onPressed: () {
                      closedByUser = true;
                      loaderDismissed = true;
                      if (Navigator.of(ctx).canPop()) Navigator.of(ctx).pop();
                      if (!completer.isCompleted) completer.complete(false);
                    },
                  ),
                ],
              ),
              content: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Preparing sponsored ad. You can close anytime.',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    final ok = await completer.future.timeout(
      const Duration(seconds: 7),
      onTimeout: () => false,
    );

    if (!loaderDismissed &&
        loaderCtx != null &&
        loaderCtx!.mounted &&
        Navigator.of(loaderCtx!).canPop()) {
      loaderDismissed = true;
      Navigator.of(loaderCtx!).pop();
    }

    if (!ok && context.mounted) {
      await _showAnimatedDialog(
        context,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF141824),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              const Expanded(child: Text('Try again later')),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
          content: Text(
            closedByUser
                ? 'Ad closed. Resetting your level without ads.'
                : 'Ads are unavailable right now. Resetting your level without ads.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return true;
    }

    return ok;
  }

  static Future<bool> handleRetry({
    required BuildContext context,
    required int levelNumber,
  }) async {
    if (_isRunning) return false;
    _isRunning = true;

    try {
      final remaining = await remainingCooldown();
      if (remaining > Duration.zero && context.mounted) {
        final secs = remaining.inSeconds.clamp(1, 60);
        await _showAnimatedDialog(
          context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF141824),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                const Expanded(child: Text('Retry Cooling Down')),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            content: Text(
              'Please wait ${secs}s before retrying again (1-minute refresh timer).',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return false;
      }

      final retriesUsed = await retryCountForLevel(levelNumber);

      if (retriesUsed == 0) {
        await _recordRetry(levelNumber);
        return true;
      }

      if (!context.mounted) return false;

      final balance = CoinService.instance.snapshot.balance;
      final canSpendCoins = balance >= coinRetryCost;

      RetryChoice? choice;
      await _showAnimatedDialog(
        context,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF141824),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFC857),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'AD OPTION',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Text('Retry Level')),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  choice = RetryChoice.cancel;
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'You already used your free restart. Choose how you want to retry:',
              ),
              const SizedBox(height: 10),
              Text(
                'Coins: $balance  •  Cost: $coinRetryCost',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                choice = RetryChoice.cancel;
                Navigator.of(ctx).pop();
              },
              child: const Text('CANCEL'),
            ),
            if (canSpendCoins)
              OutlinedButton(
                onPressed: () {
                  choice = RetryChoice.spendCoins;
                  Navigator.of(ctx).pop();
                },
                child: Text('USE $coinRetryCost COINS'),
              ),
            FilledButton.icon(
              onPressed: () {
                choice = RetryChoice.watchAd;
                Navigator.of(ctx).pop();
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('WATCH AD'),
            ),
          ],
        ),
      );

      switch (choice) {
        case RetryChoice.cancel:
        case null:
          return false;
        case RetryChoice.spendCoins:
          final spent = await CoinService.instance.spendCoins(coinRetryCost);
          if (!spent) return false;
          await _recordRetry(levelNumber);
          return true;
        case RetryChoice.watchAd:
          final ok = await _loadAndShowAdWithClose(context);
          if (!ok) return false;
          await _recordRetry(levelNumber);
          return true;
        case RetryChoice.freeRetry:
          await _recordRetry(levelNumber);
          return true;
      }
    } finally {
      _isRunning = false;
    }
  }
}
