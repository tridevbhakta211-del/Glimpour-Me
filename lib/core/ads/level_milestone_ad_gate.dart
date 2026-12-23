import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LevelMilestoneAdGate {
  LevelMilestoneAdGate._();

  static const String appOpenUnitId = 'ca-app-pub-7396765760946610/5984900240';
  static const String rewardedInterstitialUnitId = 'ca-app-pub-7396765760946610/8474057127';

  static const int milestoneInterval = 5;
  static const int milestoneCoinReward = 50;
  static const Duration fallbackWaitDuration = Duration(seconds: 60);

  static const String _coinsKey = 'glimpour_coins_balance';
  static const String _unlockedGateKey = 'glimpour_unlocked_milestone_level';
  static const String _appOpenDateKey = 'last_app_open_ad_date';

  static bool _sdkInitialized = false;
  static bool _isRunningGate = false;

  static Future<void> ensureSdkInitialized() async {
    if (_sdkInitialized) return;
    await MobileAds.instance.initialize();
    _sdkInitialized = true;
  }

  static String _todayKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Future<int> getCoins() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_coinsKey) ?? 0;
  }

  static Future<int> addCoins(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getInt(_coinsKey) ?? 0) + amount;
    await prefs.setInt(_coinsKey, next);
    return next;
  }

  static Future<int> getHighestUnlockedMilestone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_unlockedGateKey) ?? 0;
  }

  static bool isMilestoneBoundary(int completedLevel) {
    return completedLevel > 0 && completedLevel % milestoneInterval == 0;
  }

  static Future<bool> isNextLevelLocked(int completedLevel) async {
    if (!isMilestoneBoundary(completedLevel)) return false;
    final nextLevel = completedLevel + 1;
    final unlocked = await getHighestUnlockedMilestone();
    return unlocked < nextLevel;
  }

  static Future<void> showDailyAppOpenIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_appOpenDateKey) == _todayKey()) return;

    await ensureSdkInitialized();
    final completer = Completer<void>();

    AppOpenAd.load(
      adUnitId: appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) async {
              await prefs.setString(_appOpenDateKey, _todayKey());
            },
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              if (!completer.isCompleted) completer.complete();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              if (!completer.isCompleted) completer.complete();
            },
          );
          ad.show();
        },
        onAdFailedToLoad: (error) {
          if (!completer.isCompleted) completer.complete();
        },
      ),
    );

    await completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () {},
    );
  }

  /// Call after completing [completedLevel] (e.g. 5, 10, 15) or when tapping
  /// a locked next level. Unlocks [completedLevel + 1], grants 50 coins, and
  /// shows the "Welcome" thank-you popup.
  static Future<bool> unlockNextLevelWithAdOrFallback({
    required BuildContext context,
    required int completedLevel,
  }) async {
    if (!isMilestoneBoundary(completedLevel)) return true;
    final nextLevel = completedLevel + 1;

    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getInt(_unlockedGateKey) ?? 0) >= nextLevel) {
      return true;
    }

    if (_isRunningGate) return false;
    _isRunningGate = true;

    try {
      await ensureSdkInitialized();

      bool rewardGranted = false;
      bool adShown = false;

      final adCompleter = Completer<bool>();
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
                if (!adCompleter.isCompleted) {
                  adCompleter.complete(adShown || rewardGranted);
                }
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                if (!adCompleter.isCompleted) adCompleter.complete(false);
              },
            );
            ad.show(
              onUserEarnedReward: (ad, reward) {
                rewardGranted = true;
              },
            );
          },
          onAdFailedToLoad: (error) {
            if (!adCompleter.isCompleted) adCompleter.complete(false);
          },
        ),
      );

      final adSuccess = await adCompleter.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () => false,
      );

      var usedFallback = false;
      if (!adSuccess && context.mounted) {
        usedFallback = await _showOneMinuteFallbackDialog(
          context: context,
          nextLevel: nextLevel,
        );
      }

      final earned = adSuccess || rewardGranted || usedFallback;
      if (!earned) return false;

      await prefs.setInt(_unlockedGateKey, nextLevel);
      final totalCoins = await addCoins(milestoneCoinReward);

      if (context.mounted) {
        await _showThankYouWelcomeDialog(
          context: context,
          nextLevel: nextLevel,
          coinsAdded: milestoneCoinReward,
          totalCoins: totalCoins,
        );
      }
      return true;
    } finally {
      _isRunningGate = false;
    }
  }

  static Future<bool> _showOneMinuteFallbackDialog({
    required BuildContext context,
    required int nextLevel,
  }) async {
    var secondsLeft = fallbackWaitDuration.inSeconds;
    var completed = false;
    Timer? timer;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            timer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              if (secondsLeft <= 1) {
                t.cancel();
                completed = true;
                if (Navigator.of(dialogContext).canPop()) {
                  Navigator.of(dialogContext).pop();
                }
              } else {
                setState(() => secondsLeft -= 1);
              }
            });

            return PopScope(
              canPop: false,
              child: AlertDialog(
                title: Text('Unlocking Level $nextLevel'),
                content: Text(
                  'Ad unavailable right now. You will still receive '
                  '${milestoneCoinReward} coins and unlock Level $nextLevel '
                  'in ${secondsLeft}s.',
                ),
              ),
            );
          },
        );
      },
    );

    timer?.cancel();
    return completed;
  }

  static Future<void> _showThankYouWelcomeDialog({
    required BuildContext context,
    required int nextLevel,
    required int coinsAdded,
    required int totalCoins,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('Thank You Family'),
            content: Text(
              'Thank you family for watching ads and supporting me!\n\n'
              '+$coinsAdded coins added (Total: $totalCoins)\n'
              'Level $nextLevel is now unlocked.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Welcome'),
              ),
            ],
          ),
        );
      },
    );
  }
}
