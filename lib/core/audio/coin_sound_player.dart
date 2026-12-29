import 'package:flutter/services.dart';

class CoinSoundPlayer {
  CoinSoundPlayer._();

  static const MethodChannel _channel = MethodChannel('watersort/coin_sound');
  static DateTime? _lastPlayed;

  static Future<void> play() async {
    final now = DateTime.now();
    if (_lastPlayed != null && now.difference(_lastPlayed!).inMilliseconds < 90) {
      return;
    }
    _lastPlayed = now;
    try {
      await _channel.invokeMethod<void>(
        'playAsset',
        <String, dynamic>{ssetPath': 'assets/audio/coin_sound.mp3'},
      );
    } catch (_) {
      // Ignore if native/plugin handler is not registered on this build target.
    }
  }
}
