import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  static final AudioPlayer _tapPlayer = AudioPlayer();
  static final AudioPlayer _linePlayer = AudioPlayer();
  static final AudioPlayer _resultPlayer = AudioPlayer();

  static Future<void> playTap() async {
    try {
      await _tapPlayer.stop();
      await _tapPlayer.play(
        AssetSource('audio/tap.wav'),
      );
    } catch (e) {
      debugPrint('TAP SOUND ERROR: $e');
    }
  }

  static Future<void> playLine() async {
    try {
      await _linePlayer.stop();
      await _linePlayer.play(
        AssetSource('audio/line.wav'),
      );
    } catch (e) {
      debugPrint('LINE SOUND ERROR: $e');
    }
  }

  static Future<void> playWin() async {
    try {
      await _resultPlayer.stop();
      await _resultPlayer.play(
        AssetSource('audio/win.wav'),
      );
    } catch (e) {
      debugPrint('WIN SOUND ERROR: $e');
    }
  }

  static Future<void> playLose() async {
    try {
      await _resultPlayer.stop();
      await _resultPlayer.play(
        AssetSource('audio/lose.wav'),
      );
    } catch (e) {
      debugPrint('LOSE SOUND ERROR: $e');
    }
  }
}
