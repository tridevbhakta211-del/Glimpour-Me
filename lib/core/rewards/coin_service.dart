import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum RewardSource { levelClear, chestOpen, streakBonus }

class CoinSnapshot {
  const CoinSnapshot({this.balance = 0, this.totalEarned = 0, this.totalSpent = 0, this.chestsOpened = 0, this.winStreak = 0, this.chestMeter = 0});
  final int balance, totalEarned, totalSpent, chestsOpened, winStreak, chestMeter;
  CoinSnapshot copyWith({int? balance, int? totalEarned, int? totalSpent, int? chestsOpened, int? winStreak, int? chestMeter}) => CoinSnapshot(
        balance: balance ?? this.balance,
        totalEarned: totalEarned ?? this.totalEarned,
        totalSpent: totalSpent ?? this.totalSpent,
        chestsOpened: chestsOpened ?? this.chestsOpened,
        winStreak: winStreak ?? this.winStreak,
        chestMeter: chestMeter ?? this.chestMeter,
      );
}

class CoinService extends ChangeNotifier {
  CoinService._();
  static final CoinService instance = CoinService._();
  static const _k = 'glimpour_coins_v1';
  CoinSnapshot _snap = const CoinSnapshot();
  bool _loaded = false;
  CoinSnapshot get snapshot => _snap;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final p = await SharedPreferences.getInstance();
    _retroClaimed = p.getBool(_retroKey) ?? false;
    final raw = p.getString(_k);
    if (raw == null || raw.isEmpty) return;
    final m = jsonDecode(raw) as Map<String, dynamic>;
    _snap = CoinSnapshot(
      balance: (m['b'] as num?)?.toInt() ?? 0,
      totalEarned: (m['t'] as num?)?.toInt() ?? 0,
      totalSpent: (m['sp'] as num?)?.toInt() ?? 0,
      chestsOpened: (m['c'] as num?)?.toInt() ?? 0,
      winStreak: (m['s'] as num?)?.toInt() ?? 0,
      chestMeter: (m['m'] as num?)?.toInt() ?? 0,
    );
    notifyListeners();
  }

  Future<void> awardCoins(int coins, {required RewardSource source, bool incMeter = false}) async {
    await ensureLoaded();
    if (coins <= 0) return;
    _snap = _snap.copyWith(
      balance: _snap.balance + coins,
      totalEarned: _snap.totalEarned + coins,
      winStreak: source == RewardSource.levelClear ? _snap.winStreak + 1 : _snap.winStreak,
      chestMeter: incMeter ? (_snap.chestMeter + 1) % 3 : _snap.chestMeter,
    );
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode({'b': _snap.balance, 't': _snap.totalEarned, 'sp': _snap.totalSpent, 'c': _snap.chestsOpened, 's': _snap.winStreak, 'm': _snap.chestMeter}));
  }

  static const int retryCoinCost = 25;
  static const int tempTubeCoinCost = 200;
  final Set<int> _usedFreeRetryLevels = <int>{};
  int tempTubesBought = 0;

  bool hasFreeRetry(int levelNumber) => !_usedFreeRetryLevels.contains(levelNumber);

  int retryCostForLevel(int levelNumber) => hasFreeRetry(levelNumber) ? 0 : retryCoinCost;

  Future<bool> consumeRetryForLevel(int levelNumber) async {
    await ensureLoaded();
    if (hasFreeRetry(levelNumber)) {
      _usedFreeRetryLevels.add(levelNumber);
      notifyListeners();
      return true;
    }
    return spendCoins(retryCoinCost);
  }

  Future<bool> buyTempTube() async {
    await ensureLoaded();
    final ok = await spendCoins(tempTubeCoinCost);
    if (ok) {
      tempTubesBought += 1;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> spendCoins(int coins) async {
    await ensureLoaded();
    if (coins <= 0 || _snap.balance < coins) return false;
    _snap = _snap.copyWith(
      balance: _snap.balance - coins,
      totalSpent: _snap.totalSpent + coins,
    );
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode({
      'b': _snap.balance,
      't': _snap.totalEarned,
      'sp': _snap.totalSpent,
      'c': _snap.chestsOpened,
      's': _snap.winStreak,
      'm': _snap.chestMeter,
    }));
    return true;
  }

  static const int coinsPerClearedLevel = 35;
  static const _retroKey = 'glimpour_retro_claimed_v1';
  bool _retroClaimed = false;
  bool get hasClaimedRetroactive => _retroClaimed;

  Future<int> previewRetroactiveCoins(int highestCompletedLevel) async {
    await ensureLoaded();
    if (_retroClaimed || highestCompletedLevel <= 0) return 0;
    return highestCompletedLevel * coinsPerClearedLevel;
  }

  Future<int> claimRetroactiveLevelCoins(int highestCompletedLevel) async {
    await ensureLoaded();
    final p = await SharedPreferences.getInstance();
    if (_retroClaimed || p.getBool(_retroKey) == true || highestCompletedLevel <= 0) {
      _retroClaimed = true;
      return 0;
    }
    final reward = highestCompletedLevel * coinsPerClearedLevel;
    _retroClaimed = true;
    await p.setBool(_retroKey, true);
    await awardCoins(reward, source: RewardSource.levelClear);
    return reward;
  }

  int coinsForLevel(int level) {
    if (level <= 0) return 0;
    // Level-wise curve: base 35 + small step every 5 levels
    return coinsPerClearedLevel + ((level - 1) ~/ 5) * 5;
  }

  int totalLevelWiseCoins(int currentLevel) {
    if (currentLevel <= 0) return 0;
    var sum = 0;
    for (var lv = 1; lv <= currentLevel; lv++) {
      sum += coinsForLevel(lv);
    }
    return sum;
  }

  Future<int> previewLevelWiseRetroCoins(int currentLevel) async {
    await ensureLoaded();
    if (_retroClaimed || currentLevel <= 0) return 0;
    return totalLevelWiseCoins(currentLevel);
  }

  Future<int> claimLevelWiseRetroCoins(int currentLevel) async {
    await ensureLoaded();
    final p = await SharedPreferences.getInstance();
    if (_retroClaimed || p.getBool(_retroKey) == true || currentLevel <= 0) {
      _retroClaimed = true;
      return 0;
    }
    final reward = totalLevelWiseCoins(currentLevel);
    _retroClaimed = true;
    await p.setBool(_retroKey, true);
    await awardCoins(reward, source: RewardSource.levelClear);
    return reward;
  }

  Future<void> recordChestOpened() async {
    await ensureLoaded();
    _snap = _snap.copyWith(chestsOpened: _snap.chestsOpened + 1);
    notifyListeners();
  }
}
