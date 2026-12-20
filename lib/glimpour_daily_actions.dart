import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class GlimPourDailyActions {
  static const String appId = 'ca-app-pub-7396765760946610~2224419523';
  static const String dailyAdUnitId = 'ca-app-pub-7396765760946610/5998821037';
  static const String supportEmail = 'tridevbhakta211@gmail.com';
  static const String _lastAdDayKey = 'glimpour_last_daily_ad_day';

  static String _todayKey() {
    final now = DateTime.now();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }

  /// Shows an interstitial/app-open-style ad at most once per calendar day on first launch.
  static Future<void> runFirstOpenDailyAdIfNeeded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _todayKey();
      if (prefs.getString(_lastAdDayKey) == today) {
        return;
      }

      await MobileAds.instance.initialize();
      await prefs.setString(_lastAdDayKey, today);

      InterstitialAd.load(
        adUnitId: dailyAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) => ad.dispose(),
              onAdFailedToShowFullScreenContent: (ad, err) => ad.dispose(),
            );
            ad.show();
          },
          onAdFailedToLoad: (LoadAdError error) {
            debugPrint('Daily ad failed to load: ${error.message}');
          },
        ),
      );
    } catch (e) {
      debugPrint('Daily ad init error: $e');
    }
  }

  static Future<void> openGmailFeedback({String subject = 'GlimPour Feedback & Follow', String body = ''}) async {
    final uri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      queryParameters: {
        'subject': subject,
        if (body.isNotEmpty) 'body': body,
      },
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Gmail launch error: $e');
    }
  }
}
