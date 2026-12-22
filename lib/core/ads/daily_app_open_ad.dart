import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DailyAppOpenAd {
  static const String _prefKey = 'last_app_open_ad_date';
  static const String _adUnitId = 'ca-app-pub-7396765760946610/5984900240';

  static bool _isShowingAd = false;
  static bool _sdkInitialized = false;

  static String todayKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Future<bool> hasShownToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKey) == todayKey();
  }

  static Future<void> _markShownToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, todayKey());
  }

  static Future<void> _ensureSdkInitialized() async {
    if (_sdkInitialized) return;
    await MobileAds.instance.initialize();
    _sdkInitialized = true;
  }

  static Future<void> showIfNeeded({
    Duration loadTimeout = const Duration(seconds: 8),
  }) async {
    if (_isShowingAd) return;
    if (await hasShownToday()) return;

    await _ensureSdkInitialized();

    for (var attempt = 0; attempt < 2; attempt++) {
      final completed = Completer<void>();

      AppOpenAd.load(
        adUnitId: _adUnitId,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            _isShowingAd = true;
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdShowedFullScreenContent: (ad) async {
                await _markShownToday();
              },
              onAdDismissedFullScreenContent: (ad) {
                _isShowingAd = false;
                ad.dispose();
                if (!completed.isCompleted) completed.complete();
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                debugPrint('DailyAppOpenAd show failed: $error');
                _isShowingAd = false;
                ad.dispose();
                if (!completed.isCompleted) completed.complete();
              },
            );
            ad.show();
          },
          onAdFailedToLoad: (error) {
            debugPrint('DailyAppOpenAd load failed: $error');
            _isShowingAd = false;
            if (!completed.isCompleted) completed.complete();
          },
        ),
      );

      await completed.future.timeout(
        loadTimeout,
        onTimeout: () {
          _isShowingAd = false;
        },
      );

      if (await hasShownToday()) return;
    }
  }
}
