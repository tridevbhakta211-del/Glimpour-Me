import 'package:shared_preferences/shared_preferences.dart';

class GlimpourPrefs {
  static const _kSound = 'glimpour_sound_enabled';
  static const _kHaptics = 'glimpour_haptics_enabled';
  static const _kCoins = 'glimpour_coins';
  static const _kUnlockedBg = 'glimpour_unlocked_backgrounds';
  static const _kSelectedBg = 'glimpour_selected_background';
  static const _kLevelStars = 'glimpour_level_stars';

  static Future<SharedPreferences> _p() => SharedPreferences.getInstance();

  static Future<bool> soundEnabled() async => (await _p()).getBool(_kSound) ?? true;
  static Future<void> setSoundEnabled(bool v) async => (await _p()).setBool(_kSound, v);

  static Future<bool> hapticsEnabled() async => (await _p()).getBool(_kHaptics) ?? true;
  static Future<void> setHapticsEnabled(bool v) async => (await _p()).setBool(_kHaptics, v);

  static Future<int> coins() async => (await _p()).getInt(_kCoins) ?? 0;
  static Future<int> addCoins(int delta) async {
    final p = await _p();
    final next = ((p.getInt(_kCoins) ?? 0) + delta).clamp(0, 999999999);
    await p.setInt(_kCoins, next);
    return next;
  }

  static Future<List<String>> unlockedBackgrounds() async =>
      (await _p()).getStringList(_kUnlockedBg) ?? ['default_slate'];

  static Future<String> selectedBackground() async =>
      (await _p()).getString(_kSelectedBg) ?? 'default_slate';

  static Future<void> selectBackground(String id) async =>
      (await _p()).setString(_kSelectedBg, id);

  static Future<bool> unlockBackground(String id, int cost) async {
    final p = await _p();
    final owned = (p.getStringList(_kUnlockedBg) ?? ['default_slate']).toSet();
    if (owned.contains(id)) {
      await p.setString(_kSelectedBg, id);
      return true;
    }
    final balance = p.getInt(_kCoins) ?? 0;
    if (balance < cost) return false;
    await p.setInt(_kCoins, balance - cost);
    owned.add(id);
    await p.setStringList(_kUnlockedBg, owned.toList());
    await p.setString(_kSelectedBg, id);
    return true;
  }

  static Future> levelStars() async {
    final raw = (await _p()).getStringList(_kLevelStars) ?? const [];
    final out = <int, int>{};
    for (final entry in raw) {
      final parts = entry.split(':');
      if (parts.length == 2) {
        final lvl = int.tryParse(parts[0]);
        final stars = int.tryParse(parts[1]);
        if (lvl != null && stars != null) out[lvl] = stars.clamp(0, 3);
      }
    }
    return out;
  }

  static Future<int> recordLevelStars(int levelIndex, int stars) async {
    final p = await _p();
    final map = await levelStars();
    final prev = map[levelIndex] ?? 0;
    final clamped = stars.clamp(0, 3);
    final earnedDelta = clamped > prev ? (clamped - prev) : 0;
    if (clamped > prev) map[levelIndex] = clamped;
    await p.setStringList(
      _kLevelStars,
      map.entries.map((e) => '${e.key}:${e.value}').toList(),
    );
    return earnedDelta;
  }
}
