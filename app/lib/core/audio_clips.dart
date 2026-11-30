/// Short bundled clips (words, sentences, sound effects) played with no load
/// delay. See [AudioClips].
///
/// Android/iOS use audioplayers (audio_clips_native.dart). The web build uses
/// the Web Audio API instead (audio_clips_web.dart): browsers, iOS Safari in
/// particular, ignore preloading for media elements and start them late.
library;

export 'audio_clips_native.dart'
    if (dart.library.js_interop) 'audio_clips_web.dart';
