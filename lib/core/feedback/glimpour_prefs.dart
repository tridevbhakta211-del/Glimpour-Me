import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class GlimpourPrefs {
  static final ValueNotifier<bool> snowfallNotifier = ValueNotifier<bool>(true);
  static const _starsKey = 'glimpour_level_stars_v1';
  static const _coinsKey = 'glimpour_coins_v1';

  static Future<Map<int, int>> levelStars() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_starsKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (k, v) => MapEntry(int.tryParse(k) ?? 0, (v as num).toInt()),
    );
  }

  static Future<int> recordLevelStars(int levelIndex, int stars) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await levelStars();
    final prev = current[levelIndex] ?? 0;
    final best = stars > prev ? stars : prev;
    current[levelIndex] = best;
    await prefs.setString(
      _starsKey,
      jsonEncode(current.map((k, v) => MapEntry(k.toString(), v))),
    );
    return best - prev;
  }

  static Future<int> getCoins() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_coinsKey) ?? 0;
  }

  static Future<int> addCoins(int delta) async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getInt(_coinsKey) ?? 0) + delta;
    await prefs.setInt(_coinsKey, next);
    return next;
  }

  static const _soundKey = 'glimpour_sound_enabled_v1';
  static const _hapticsKey = 'glimpour_haptics_enabled_v1';

  static Future<bool> soundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_soundKey) ?? true;
  }

  static Future<bool> hapticsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hapticsKey) ?? true;
  }

  static Future<void> setSoundEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundKey, value);
  }

  static Future<void> setHapticsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hapticsKey, value);
  }

  static const _colorblindKey = 'glimpour_colorblind_patterns_v1';
  static const _snowfallKey = 'glimpour_snowfall_enabled_v1';

  static Future<bool> colorblindPatterns() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_colorblindKey) ?? false;
  }

  static Future<void> setColorblindPatterns(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_colorblindKey, value);
  }

  static Future<bool> snowfallEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getBool(_snowfallKey) ?? true;
    snowfallNotifier.value = v;
    return v;
  }

  static Future<void> setSnowfallEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_snowfallKey, value);
    snowfallNotifier.value = value;
  }
}
