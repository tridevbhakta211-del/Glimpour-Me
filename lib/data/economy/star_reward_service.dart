import 'package:watersort/core/audio/coin_sound_player.dart';
import '../../core/feedback/glimpour_prefs.dart';

class BackgroundPack {
  final String id;
  final String label;
  final int costCoins;
  final int startColor;
  final int endColor;

  const BackgroundPack({
    required this.id,
    required this.label,
    required this.costCoins,
    required this.startColor,
    required this.endColor,
  });
}

class WinRewardResult {
  final int stars;
  final int winCoins;
  final int starBonusCoins;
  final int totalCoinsEarned;

  const WinRewardResult({
    required this.stars,
    required this.winCoins,
    required this.starBonusCoins,
    required this.totalCoinsEarned,
  });
}

class StarRewardService {
  static const List<BackgroundPack> backgrounds = [
    BackgroundPack(id: 'default_slate', label: 'Slate Pulse', costCoins: 0, startColor: 0xFF080D17, endColor: 0xFF132038),
    BackgroundPack(id: 'crimson_lab', label: 'Crimson Pour', costCoins: 120, startColor: 0xFF280914, endColor: 0xFF5A1128),
    BackgroundPack(id: 'cobalt_wave', label: 'Cobalt Rim', costCoins: 240, startColor: 0xFF071A33, endColor: 0xFF0E4175),
    BackgroundPack(id: 'neon_aurora', label: 'Aurora Tube', costCoins: 400, startColor: 0xFF180A36, endColor: 0xFF0B3F4A),
  ];

  static int computeStars({required int movesUsed, required int parMoves}) {
    if (movesUsed <= parMoves) return 3;
    if (movesUsed <= (parMoves * 1.35).ceil()) return 2;
    return 1;
  }

  static Future<WinRewardResult> grantWinReward({
    required int levelIndex,
    required int movesUsed,
    required int parMoves,
  }) async {
    final stars = computeStars(movesUsed: movesUsed, parMoves: parMoves);
    const baseWinCoins = 25;
    final newStarDelta = await GlimpourPrefs.recordLevelStars(levelIndex, stars);
    final starBonusCoins = newStarDelta * 15;
    final totalEarned = baseWinCoins + starBonusCoins;
    await GlimpourPrefs.addCoins(totalEarned);
    await CoinSoundPlayer.play();
    return WinRewardResult(
      stars: stars,
      winCoins: baseWinCoins,
      starBonusCoins: starBonusCoins,
      totalCoinsEarned: totalEarned,
    );
  }
}
