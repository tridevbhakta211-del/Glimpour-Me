import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RetryRewardAd {
  RetryRewardAd._();

  static const String rewardedInterstitialUnitId =
      'ca-app-pub-7396765760946610/8474057127';

  static const Duration cooldown = Duration(minutes: 30);
  static const String _lastAdEpochMsKey = 'glimpour_last_retry_ad_epoch_ms';
  static const String _retriedLevelsKey = 'glimpour_retried_levels_v1';

  static bool _sdkInitialized = false;
  static bool _isRunning = false;

  static Future<void> _ensureSdk() async {
    if (_sdkInitialized) return;
    await MobileAds.instance.initialize();
    _sdkInitialized = true;
  }

  static Future<bool> isInCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_lastAdEpochMsKey) ?? 0;
    if (lastMs <= 0) return false;
    final elapsed = DateTime.now().millisecondsSinceEpoch - lastMs;
    return elapsed < cooldown.inMilliseconds;
  }

  static Future<bool> hasRetriedLevelBefore(int levelNumber) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_retriedLevelsKey) ?? const <String>[];
    return list.contains(levelNumber.toString());
  }

  static Future<void> _markLevelRetried(int levelNumber) async {
    final prefs = await SharedPreferences.getInstance();
    final set = (prefs.getStringList(_retriedLevelsKey) ?? const <String>[]).toSet();
    set.add(levelNumber.toString());
    await prefs.setStringList(_retriedLevelsKey, set.toList());
  }

  static Future<void> _markCooldownStarted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _lastAdEpochMsKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Returns true if retry should proceed.
  /// Shows a Rewarded Interstitial ad ONLY if:
  /// 1) The 30-minute global cooldown has expired, AND
  /// 2) This [levelNumber] has not already used its retry ad.
  /// After an ad is shown, starts the 30-minute cooldown so no other level shows an ad.
  static Future<bool> handleRetry({
    required BuildContext context,
    required int levelNumber,
  }) async {
    if (_isRunning) return false;
    _isRunning = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final retriedSet =
          (prefs.getStringList(_retriedLevelsKey) ?? const <String>[]).toSet();
      final alreadyRetriedLevel = retriedSet.contains(levelNumber.toString());
      final inCooldown = await isInCooldown();

      if (inCooldown || alreadyRetriedLevel) {
        return true;
      }

      await _ensureSdk();

      var adShown = false;
      var rewardEarned = false;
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

      final success = await completer.future.timeout(
        const Duration(seconds: 7),
        onTimeout: () => false,
      );

      if (success) {
        await _markLevelRetried(levelNumber);
        await _markCooldownStarted();
        if (context.mounted) {
          await _showWelcomePopup(context);
        }
      }

      // Smooth retry flow: never hard-block retry on no-fill/timeout.
      return true;
    } finally {
      _isRunning = false;
    }
  }

  static Future<void> _showWelcomePopup(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('Thank You Family'),
            content: const Text(
              'Thank you family for watching ads and supporting me!',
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
