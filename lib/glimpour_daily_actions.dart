import 'dart:async';

import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart' hide ScaffoldMessengerState, ScaffoldMessenger, SnackBar, SnackBarBehavior;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GlimPourDailyActions {
  GlimPourDailyActions._();

  static final GlimPourDailyActions instance = GlimPourDailyActions._();

  /// Attached to MaterialApp.scaffoldMessengerKey so the thank-you snackbar
  /// can appear even when triggered from main().
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  // Official Google Android test interstitial ID.
  // Replace with your real AdMob interstitial ad unit ID before Play Store release.
  static const String _testInterstitialId =
      'ca-app-pub-7396765760946610/8474057127';

  static const String _lastShownKey = 'glimpour_last_daily_ad_day';

  bool _initialized = false;
  bool _busy = false;

  String _dayKey(DateTime now) {
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Compatibility wrapper called from lib/main.dart.
  static Future<void> runFirstOpenDailyAdIfNeeded() {
    return instance.showOnceDailyOnFirstOpen(null);
  }

  Future<void> showOnceDailyOnFirstOpen(
    BuildContext? context, {
    String adUnitId = _testInterstitialId,
    VoidCallback? onDone,
  }) async {
    if (_busy) {
      onDone?.call();
      return;
    }
    _busy = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _dayKey(DateTime.now());
      if (prefs.getString(_lastShownKey) == today) {
        onDone?.call();
        return;
      }

      if (!_initialized) {
        await MobileAds.instance.initialize();
        _initialized = true;
      }

      final completer = Completer<bool>();
      InterstitialAd? loadedAd;

      await InterstitialAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            loadedAd = ad;
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdShowedFullScreenContent: (ad) async {
                try {
                  await prefs.setString(_lastShownKey, today);
                } catch (_) {}
              },
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                if (!completer.isCompleted) completer.complete(true);
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                if (!completer.isCompleted) completer.complete(false);
              },
            );
            try {
              ad.show();
            } catch (_) {
              ad.dispose();
              if (!completer.isCompleted) completer.complete(false);
            }
          },
          onAdFailedToLoad: (LoadAdError error) {
            if (!completer.isCompleted) completer.complete(false);
          },
        ),
      );

      final showed = await completer.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () {
          loadedAd?.dispose();
          return false;
        },
      );

      if (showed) {
        final messenger = (context != null && context.mounted)
            ? ScaffoldMessenger.maybeOf(context)
            : messengerKey.currentState;
        messenger?.showSnackBar(
          const SnackBar(
            content: Text(
              'THANK YOU FOR SUPPORTING THE CREATOR',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.8),
            ),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (_) {
      // Never block app startup or crash on ad/prefs errors.
    } finally {
      _busy = false;
      onDone?.call();
    }
  }
}
