import 'package:audioplayers/audioplayers.dart';

class BgmPlayer {
  BgmPlayer._();
  static final BgmPlayer instance = BgmPlayer._();

  final AudioPlayer _player = AudioPlayer();
  bool _initialized = false;
  bool _muted = false;

  // 0.5 = 50% volume target; adjust slightly if needed.
  static const double defaultVolume = 0.5;

  Future<void> ensurePlaying({double volume = defaultVolume}) async {
    if (_muted) return;
    if (!_initialized) {
      _initialized = true;
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setPlayerMode(PlayerMode.mediaPlayer);
      await _player.setVolume(volume);
      await _player.play(AssetSource('audio/bgm_loop_balanced.mp3'));
      return;
    }
    if (_player.state != PlayerState.playing) {
      await _player.setVolume(volume);
      await _player.resume();
    }
  }

  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (muted) {
      await _player.pause();
    } else {
      await ensurePlaying();
    }
  }

  Future<void> pauseForLifecycle() async {
    if (_player.state == PlayerState.playing) {
      await _player.pause();
    }
  }

  Future<void> resumeFromLifecycle() async {
    if (!_muted && _initialized) {
      await _player.resume();
    }
  }

  Future<void> dispose() async {
    _initialized = false;
    await _player.dispose();
  }
}
