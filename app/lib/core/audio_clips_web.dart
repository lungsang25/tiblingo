import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'audio_clips_native.dart' as media_element;

/// One AudioContext for the whole app, created on first use.
web.AudioContext? _sharedContext;

web.AudioContext get _context => _sharedContext ??= _createContext();

web.AudioContext _createContext() {
  final ctx = web.AudioContext();

  // iOS mutes Web Audio when the ring/silent switch is on, unlike <audio>.
  // Safari 16.4+ lets a page opt out, as a media player would.
  final session = (web.window.navigator as JSObject)['audioSession'];
  if (session.isA<JSObject>()) {
    (session as JSObject)['type'] = 'playback'.toJS;
  }

  // Browsers start the context suspended and only let a user gesture resume
  // it. play() resumes it inside the tap; these listeners also catch any
  // other tap, and recover after iOS suspends it (e.g. the app was hidden).
  final unlock = ((web.Event _) => _resume(ctx)).toJS;
  for (final type in const ['touchend', 'click', 'keydown']) {
    web.document.addEventListener(type, unlock, true.toJS);
  }
  return ctx;
}

void _resume(web.AudioContext ctx) {
  if (ctx.state == 'running') return;
  ctx.resume().toDart.then<void>((_) {}, onError: (Object _) {});
}

/// Decoded clips, keyed by path. Shared by every [AudioClips] so a word heard
/// in one exercise plays instantly in the next. Null if the clip is missing.
final _buffers = <String, Future<web.AudioBuffer?>>{};

Future<web.AudioBuffer?> _load(String path) =>
    _buffers.putIfAbsent(path, () async {
      try {
        final data = await rootBundle.load('assets/$path');
        // decodeAudioData takes ownership of (detaches) the buffer: give it
        // a copy rather than the bundle's own bytes.
        final bytes = Uint8List.fromList(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        return await _context.decodeAudioData(bytes.buffer.toJS).toDart;
      } catch (e) {
        debugPrint('Could not load $path: $e');
        return null;
      }
    });

/// Plays short bundled clips with no load delay (web build).
///
/// Clips are downloaded and decoded into memory by [preload], then played
/// through the Web Audio API, which starts sound immediately. Same interface
/// as the audioplayers version used on Android and iOS.
class AudioClips {
  final _playing = <web.AudioBufferSourceNode>{};

  /// Slowed-down plays. Web Audio can only slow a clip by lowering its pitch,
  /// so these go through a media element, which keeps the voice natural.
  media_element.AudioClips? _slow;

  /// Start loading clips now so the first play is instant.
  void preload(Iterable<String> paths) {
    for (final path in paths) {
      _load(path);
    }
  }

  /// Plays [path] from the start, stopping this set's other clips. Returns
  /// false if the clip is missing or couldn't be played.
  Future<bool> play(String path, {double rate = 1}) async {
    // Must happen before any await, while the browser still counts this as
    // part of the user's tap.
    final ctx = _context;
    _resume(ctx);

    if (rate != 1) {
      _stopBuffers();
      return (_slow ??= media_element.AudioClips()).play(path, rate: rate);
    }

    final buffer = await _load(path);
    if (buffer == null) return false;
    try {
      stop();
      final source = ctx.createBufferSource()..buffer = buffer;
      source.connect(ctx.destination);
      source.onended = ((web.Event _) => _playing.remove(source)).toJS;
      _playing.add(source);
      source.start();
      return true;
    } catch (e) {
      debugPrint('Could not play $path: $e');
      return false;
    }
  }

  /// Stops whatever this set is playing.
  void stop() {
    _stopBuffers();
    _slow?.stop();
  }

  void _stopBuffers() {
    for (final source in _playing) {
      try {
        source.stop();
      } catch (_) {}
    }
    _playing.clear();
  }

  void dispose() {
    _stopBuffers();
    _slow?.dispose();
    _slow = null;
  }
}
