import 'package:web/web.dart' as web;

web.HTMLElement? _probe;

/// Pixels of bottom safe area reported by the browser (0 when there is none).
double bottomSafeAreaInset() {
  final probe = _probe ??=
      (web.document.createElement('div') as web.HTMLElement)
        ..style.cssText =
            'position:fixed;left:0;bottom:0;width:0;visibility:hidden;'
            'pointer-events:none;padding-bottom:env(safe-area-inset-bottom,0px)';
  if (probe.parentNode == null) web.document.body?.append(probe);
  final padding = web.window.getComputedStyle(probe).paddingBottom;
  return double.tryParse(padding.replaceAll('px', '')) ?? 0;
}
