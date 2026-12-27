import 'package:flutter/services.dart';
import '../feedback/glimpour_prefs.dart';

enum GlimpourCue { tap, pour, completeTube, win, error }

class GlimpourFeedback {
  GlimpourFeedback._();
  static final GlimpourFeedback instance = GlimpourFeedback._();

  bool soundEnabled = true;
  bool hapticsEnabled = true;

  Future<void> init() async {
    soundEnabled = await GlimpourPrefs.soundEnabled();
    hapticsEnabled = await GlimpourPrefs.hapticsEnabled();
  }

  Future<void> toggleSound() async {
    soundEnabled = !soundEnabled;
    await GlimpourPrefs.setSoundEnabled(soundEnabled);
  }

  Future<void> toggleHaptics() async {
    hapticsEnabled = !hapticsEnabled;
    await GlimpourPrefs.setHapticsEnabled(hapticsEnabled);
    if (hapticsEnabled) {
      await HapticFeedback.selectionClick();
    }
  }

  Future<void> play(GlimpourCue cue) async {
    if (hapticsEnabled) {
      switch (cue) {
        case GlimpourCue.tap:
          await HapticFeedback.selectionClick();
        case GlimpourCue.pour:
          await HapticFeedback.lightImpact();
        case GlimpourCue.completeTube:
          await HapticFeedback.mediumImpact();
        case GlimpourCue.win:
          await HapticFeedback.heavyImpact();
        case GlimpourCue.error:
          await HapticFeedback.vibrate();
      }
    }
    if (soundEnabled) {
      await SystemSound.play(
        cue == GlimpourCue.error ? SystemSoundType.alert : SystemSoundType.click,
      );
    }
  }

  Future<void> runHaptic(Future<void> Function() action) async {
    if (!hapticsEnabled) return;
    await action();
  }
}
