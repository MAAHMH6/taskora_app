import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Audible UI feedback using synthesized WAV assets + haptics.
class Sfx {
  static bool enabled = true;
  static AudioPlayer? _player;

  static void play(String effect) {
    if (!enabled) return;

    // Haptics
    switch (effect) {
      case 'task_complete':
      case 'focus_done':
        HapticFeedback.mediumImpact();
        break;
      case 'task_add':
      case 'notify':
        HapticFeedback.lightImpact();
        break;
      case 'error':
        HapticFeedback.heavyImpact();
        break;
      default:
        HapticFeedback.selectionClick();
    }

    // Audio playback via bundled WAV assets
    const allowed = {'tap', 'tab_switch', 'task_add', 'task_complete', 'notify', 'focus_done', 'error'};
    final file = allowed.contains(effect) ? effect : 'tap';
    try {
      _player ??= AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
      _player!.stop().then((_) => _player!.play(AssetSource('sounds/$file.wav'))).catchError((_) {});
    } catch (_) {
      // Safe fallback in headless/widget tests
      try {
        SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
  }
}
