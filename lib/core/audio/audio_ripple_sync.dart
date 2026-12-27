import 'package:flutter/foundation.dart';
import 'package:watersort/core/audio/bgm_player.dart';

class AudioRippleSync {
  AudioRippleSync._();
  static final AudioRippleSync instance = AudioRippleSync._();

  final ValueNotifier<bool> bgmMuted = ValueNotifier<bool>(false);
  final ValueNotifier<bool> ripplesDisabled = ValueNotifier<bool>(false);

  Future<void> setBgmMuted(bool muted) async {
    bgmMuted.value = muted;
    await BgmPlayer.instance.setMuted(muted);
  }

  void setRipplesDisabled(bool disabled) {
    ripplesDisabled.value = disabled;
  }
}
