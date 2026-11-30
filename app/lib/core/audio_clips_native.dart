import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays short bundled clips with no load delay.
///
/// Each clip gets its own player, loaded up front by [preload] and kept ready
/// (ReleaseMode.stop), so playing only rewinds and resumes. Call [dispose]
/// when the owning screen goes away.
class AudioClips {
  final _players = <String, Future<AudioPlayer?>>{};
  final _rates = <String, double>{};

  /// Loads [path] (relative to assets/, see Media) once; null if missing.
  Future<AudioPlayer?> _load(String path) =>
      _players.putIfAbsent(path, () async {
        final player = AudioPlayer();
        try {
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setSource(AssetSource(path));
          _rates[path] = 1; // players start at normal speed
          return player;
        } catch (e) {
          debugPrint('Could not load $path: $e');
          try {
            await player.dispose();
          } catch (_) {}
          return null;
        }
      });

  /// Start loading clips now so the first play is instant.
  void preload(Iterable<String> paths) {
    for (final path in paths) {
      _load(path);
    }
  }

  /// Plays [path] from the start, stopping this set's other clips. Returns
  /// false if the clip is missing or couldn't be played.
  Future<bool> play(String path, {double rate = 1}) async {
    final player = await _load(path);
    if (player == null) return false;
    try {
      for (final MapEntry(:key, :value) in _players.entries) {
        if (key != path) value.then((p) => p?.stop()).catchError((_) {});
      }
      // Skip calls that aren't needed: each adds a round trip before sound.
      if (_rates[path] != rate) {
        await player.setPlaybackRate(rate);
        _rates[path] = rate;
      }
      // A finished or fresh clip is already at the start (ReleaseMode.stop).
      if (player.state == PlayerState.playing ||
          player.state == PlayerState.paused) {
        await player.seek(Duration.zero);
      }
      await player.resume();
      return true;
    } catch (e) {
      debugPrint('Could not play $path: $e');
      return false;
    }
  }

  /// Stops whatever this set is playing.
  void stop() {
    for (final player in _players.values) {
      player.then((p) => p?.stop()).catchError((_) {});
    }
  }

  void dispose() {
    for (final player in _players.values) {
      player.then((p) => p?.dispose()).catchError((_) {});
    }
    _players.clear();
  }
}
