/// The height of the device's bottom safe area (iPhone home-indicator bar).
///
/// Flutter's web build doesn't report it, so `SafeArea` adds no bottom padding
/// on an iPhone and the bottom of every page sits under the bar. On the web
/// this reads the browser's `env(safe-area-inset-bottom)` instead; elsewhere
/// Flutter already knows it and this is 0. Needs `viewport-fit=cover` in
/// web/index.html, otherwise the browser reports 0.
library;

export 'safe_area_inset_stub.dart'
    if (dart.library.js_interop) 'safe_area_inset_web.dart';
