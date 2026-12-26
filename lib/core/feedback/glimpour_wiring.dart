import 'package:flutter/material.dart';
import '../audio/glimpour_feedback.dart';
import '../../data/economy/star_reward_service.dart';
import '../../ui/features/game/widgets/glimpour_game_polish.dart';
import 'suggestion_mailer.dart';

Future<void> glimpourBootstrap() async {
  await GlimpourFeedback.instance.init();
}

Widget wrapCompactTap({
  required Widget child,
  VoidCallback? onTap,
  double maxRadius = 22,
}) {
  return CompactCircleTap(
    maxRadius: maxRadius,
    onTap: onTap,
    child: child,
  );
}

Widget buildHomeTopControls({
  required bool soundOn,
  required bool hapticsOn,
  required VoidCallback onToggleSound,
  required VoidCallback onToggleHaptics,
  Widget? trailing,
}) {
  return TopBorderAudioHapticBar(
    soundOn: soundOn,
    hapticsOn: hapticsOn,
    onToggleSound: onToggleSound,
    onToggleHaptics: onToggleHaptics,
    trailing: trailing,
  );
}

Widget wrapTubeSolidGlow({
  required bool isCompleted,
  required Color glowColor,
  required Widget child,
}) {
  return SolidTubeGlowFrame(
    isCompleted: isCompleted,
    glowColor: glowColor,
    child: child,
  );
}

Future<WinRewardResult> applyLevelWinReward({
  required int levelIndex,
  required int movesUsed,
  required int parMoves,
}) async {
  final result = await StarRewardService.grantWinReward(
    levelIndex: levelIndex,
    movesUsed: movesUsed,
    parMoves: parMoves,
  );
  await GlimpourFeedback.instance.play(GlimpourCue.win);
  return result;
}

Future<void> triggerSuggestionEmail(
  BuildContext context, {
  String body = '',
}) async {
  final opened = await SuggestionMailer.openSuggestionMail(body: body);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        opened
            ? 'Opening mail app for tridevbhakta211@gmail.com'
            : 'Copied tridevbhakta211@gmail.com to clipboard',
      ),
    ),
  );
}
