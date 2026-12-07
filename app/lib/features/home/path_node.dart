import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/pressable.dart';

IconData iconForKind(String kind) => switch (kind) {
  'practice' => Icons.fitness_center_rounded,
  'review' => Icons.emoji_events_rounded,
  'chest' => Icons.inventory_2_rounded,
  _ => Icons.star_rounded,
};

/// One circular lesson button on the learning path.
class PathNode extends StatelessWidget {
  const PathNode({
    super.key,
    required this.lesson,
    required this.unitColor,
    required this.onTap,
    this.jumpHere = false,
  });

  static const double size = 72;

  final LessonNode lesson;
  final Color unitColor;
  final VoidCallback onTap;

  /// First node of a later unit: offers the jump-ahead test.
  final bool jumpHere;

  @override
  Widget build(BuildContext context) {
    final isCurrent = lesson.status == NodeStatus.current;
    final node = lesson.kind == 'chest' ? _chest() : _circle();
    return SizedBox(
      width: 110,
      height: 100,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (isCurrent && lesson.kind != 'chest')
            CustomPaint(
              key: const Key('node-progress-ring'),
              size: const Size.square(size + 22),
              painter: _ProgressRing(
                progress: lesson.sessionsDone / lesson.sessions,
                color: unitColor,
              ),
            ),
          node,
          if (isCurrent || jumpHere)
            Positioned(
              top: jumpHere ? -48 : -30,
              child: _Bouncing(
                child: _StartBubble(
                  color: unitColor,
                  large: jumpHere,
                  label: switch (lesson.kind) {
                    _ when jumpHere => 'JUMP HERE?',
                    'chest' => 'OPEN',
                    // part-way through the node's plays
                    _ when lesson.sessionsDone > 0 => 'CONTINUE',
                    _ => 'START',
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _circle() {
    // The jump-here node is still locked, but is drawn live in its unit's
    // colour (the same as that unit's header bar) so it invites a tap.
    final locked = lesson.status == NodeStatus.locked && !jumpHere;
    final (face, icon) = switch (lesson.status) {
      // Completed keeps its unit's colour, with two slanted shine streaks
      // (_ShinePainter) to set it apart from the flat START circle.
      NodeStatus.completed => (unitColor, Colors.white),
      NodeStatus.current => (unitColor, Colors.white),
      NodeStatus.locked when jumpHere => (unitColor, Colors.white),
      NodeStatus.locked => (AppColors.locked, AppColors.lockedDark),
    };
    final hsl = HSLColor.fromColor(face);
    final top = hsl
        .withLightness((hsl.lightness + (locked ? 0.05 : 0.12)).clamp(0.0, 1.0))
        .toColor();
    final bottom = darken(face, locked ? 0.03 : 0.06);
    // The START (current) and JUMP HERE? circles are flat, with no shine.
    final flat = jumpHere || lesson.status == NodeStatus.current;
    // Completed circles are flat too, crossed by two slanted shine streaks.
    final shiny = !jumpHere && lesson.status == NodeStatus.completed;
    return Semantics(
      button: true,
      label: jumpHere
          ? 'Jump here: test out of the units before this one'
          : '${lesson.title}, ${lesson.status.name}',
      child: SizedBox(
        width: size,
        height: size - 4,
        child: Pressable3D(
          key: Key('node-${lesson.id}'),
          borderRadius: const BorderRadius.all(Radius.elliptical(size / 2, 33)),
          color: face,
          // flat circles are a plain colour, matching their unit header
          gradient: flat || shiny
              ? null
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [top, bottom],
                ),
          // the jump node sits on its solid lip alone, no soft drop shadow
          shadows: jumpHere
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: locked ? 0.10 : 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 5),
                  ),
                ],
          lipColor: locked ? const Color(0xFFC4C4C4) : darken(face, 0.16),
          lip: jumpHere ? 9 : 8,
          onTap: onTap,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (shiny)
                const Positioned.fill(
                  child: CustomPaint(
                    key: Key('node-shine'),
                    painter: _ShinePainter(),
                  ),
                ),
              // glossy highlight on the top of the dome (locked circles)
              if (!flat && !shiny)
                Positioned(
                  top: 5,
                  child: Container(
                    width: size * 0.6,
                    height: 13,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: locked ? 0.55 : 0.38),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              if (jumpHere)
                const CustomPaint(
                  size: Size(38, 26),
                  painter: _FastForwardPainter(),
                )
              else
                Icon(
                  switch (lesson.status) {
                    NodeStatus.locked => Icons.lock_rounded,
                    _ => iconForKind(lesson.kind),
                  },
                  color: icon,
                  size: locked ? 32 : 36,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(
                        alpha: locked ? 0.0 : 0.25,
                      ),
                      offset: const Offset(0, 2),
                      blurRadius: 2,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chest() {
    return Semantics(
      button: true,
      label: 'Treasure chest, ${lesson.status.name}',
      child: GestureDetector(
        key: Key('node-${lesson.id}'),
        onTap: onTap,
        child: TreasureChest(status: lesson.status, size: 92),
      ),
    );
  }
}

/// Two slanted white streaks across a completed circle's face: a wide one
/// and a thin one beside it, leaning right, clipped to the oval.
class _ShinePainter extends CustomPainter {
  const _ShinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final face = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        face,
        Radius.elliptical(size.width / 2, size.height / 2),
      ),
    );
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(0.6); // about 35 degrees, leaning right
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.3);
    final w = size.width, h = size.height * 2;
    // wide streak, then a thin one to its right
    canvas.drawRect(Rect.fromLTWH(-0.30 * w, -h / 2, 0.15 * w, h), paint);
    canvas.drawRect(Rect.fromLTWH(-0.08 * w, -h / 2, 0.06 * w, h), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShinePainter oldDelegate) => false;
}

/// Drawn, shaded treasure chest. Locked chests are black-and-white; a chest
/// you can open (or have opened) shows its full wood-and-gold colour.
class TreasureChest extends StatelessWidget {
  const TreasureChest({super.key, required this.status, this.size = 76});

  final NodeStatus status;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 0.9,
    child: CustomPaint(painter: _ChestPainter(status)),
  );
}

class _Palette {
  const _Palette({
    required this.wood,
    required this.woodDark,
    required this.strapLight,
    required this.strapMid,
    required this.clasp,
    required this.base,
    required this.gold,
  });

  final Color wood, woodDark, strapLight, strapMid, clasp, base, gold;

  static const color = _Palette(
    wood: Color(0xFFC58230),
    woodDark: Color(0xFFAB7127),
    strapLight: Color(0xFFF7D4AE),
    strapMid: Color(0xFFE6B88D),
    clasp: Color(0xFFFCEBDD),
    base: Color(0xFFE6E6E6),
    gold: Color(0xFFFFC800),
  );

  static const grey = _Palette(
    wood: Color(0xFF8E8E8E),
    woodDark: Color(0xFF777777),
    strapLight: Color(0xFFE2E2E2),
    strapMid: Color(0xFFC6C6C6),
    clasp: Color(0xFFF2F2F2),
    base: Color(0xFFEDEDED),
    gold: Color(0xFFD0D0D0),
  );
}

/// Flat, chunky chest: brown planks, peach straps at both ends, a belt with a
/// round clasp. Locked chests use the same drawing in greys.
class _ChestPainter extends CustomPainter {
  _ChestPainter(this.status);

  final NodeStatus status;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final c = status == NodeStatus.locked ? _Palette.grey : _Palette.color;
    final open = status == NodeStatus.completed;

    RRect rr(double l, double t, double r, double b, double radius) =>
        RRect.fromLTRBR(
          l * w,
          t * h,
          r * w,
          b * h,
          Radius.circular(radius * w),
        );
    void fill(RRect r, Color col) => canvas.drawRRect(r, Paint()..color = col);

    // soft grey base the chest sits on
    fill(rr(0.12, 0.8, 0.88, 0.97, 0.07), c.base);

    // planks
    final top = open ? 0.3 : 0.12;
    fill(rr(0.22, top, 0.78, 0.86, 0.025), c.wood);
    if (open) {
      // gold heaped in the opening
      fill(rr(0.24, 0.2, 0.76, 0.36, 0.06), c.gold);
      for (final x in [0.36, 0.52, 0.66]) {
        canvas.drawCircle(
          Offset(w * x, h * 0.24),
          w * 0.035,
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
      }
      // lid, tipped back above the body
      fill(rr(0.22, 0.0, 0.78, 0.16, 0.05), c.wood);
    }
    final g1 = open ? 0.46 : 0.3, g2 = open ? 0.7 : 0.66;
    fill(rr(0.22, g1, 0.78, g1 + 0.07, 0.0), c.woodDark);
    fill(rr(0.22, g2, 0.78, g2 + 0.07, 0.0), c.woodDark);

    // straps at both ends: light upper half, darker lower half
    for (final (l, r) in [(0.09, 0.31), (0.69, 0.91)]) {
      final strapTop = open ? 0.26 : 0.1;
      fill(rr(l, strapTop, r, 0.86, 0.055), c.strapMid);
      fill(rr(l, strapTop, r, 0.54, 0.055), c.strapLight);
      // side bulge that gives the strap its rounded, wrapped look
      final out = l < 0.5 ? l - 0.025 : l + 0.025;
      fill(
        l < 0.5
            ? rr(out, strapTop + 0.14, r - 0.08, 0.58, 0.05)
            : rr(l + 0.08, strapTop + 0.14, r + 0.025, 0.58, 0.05),
        c.strapLight,
      );
      fill(
        l < 0.5
            ? rr(out, 0.54, r - 0.08, 0.6, 0.0)
            : rr(l + 0.08, 0.54, r + 0.025, 0.6, 0.0),
        c.strapMid,
      );
      if (open) {
        // lid straps
        fill(rr(l, 0.0, r, 0.16, 0.05), c.strapLight);
      }
    }

    // belt across the middle
    fill(rr(0.09, 0.5, 0.91, 0.66, 0.04), c.strapMid);
    fill(rr(0.09, 0.5, 0.91, 0.545, 0.03), c.strapLight);

    // round clasp
    final centre = Offset(w * 0.5, h * 0.58);
    canvas.drawCircle(centre, w * 0.115, Paint()..color = c.strapMid);
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: w * 0.115),
      math.pi,
      math.pi,
      true,
      Paint()..color = c.strapLight,
    );
    canvas.drawCircle(centre, w * 0.07, Paint()..color = c.clasp);
  }

  @override
  bool shouldRepaint(_ChestPainter old) => old.status != status;
}

/// Grey ring around the current node, filled clockwise from the top in the
/// unit colour by the share of its sessions done (1 of 4 → a quarter).
class _ProgressRing extends CustomPainter {
  const _ProgressRing({required this.progress, required this.color});

  final double progress;
  final Color color;

  static const _width = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - _width) / 2,
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      stroke..color = AppColors.border,
    );
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        stroke..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressRing old) =>
      old.progress != progress || old.color != color;
}

class _StartBubble extends StatelessWidget {
  const _StartBubble({
    required this.color,
    required this.label,
    this.large = false,
  });

  final Color color;
  final String label;

  /// The bigger, heavier-outlined bubble used for JUMP HERE?.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final stroke = large ? 3.0 : 2.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: large
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(large ? 16 : 12),
            border: Border.all(color: AppColors.border, width: stroke),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: large ? 18 : null,
              fontWeight: FontWeight.w900,
              letterSpacing: large ? 0.8 : 0.5,
            ),
          ),
        ),
        CustomPaint(
          size: large ? const Size(20, 11) : const Size(14, 8),
          painter: _TailPainter(stroke),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  const _TailPainter(this.stroke);

  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, -stroke)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, -stroke);
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.stroke != stroke;
}

/// Chunky "fast forward" mark for the jump node: two white, round-cornered
/// triangles, the second tucked against the tip of the first.
class _FastForwardPainter extends CustomPainter {
  const _FastForwardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const r = 2.5; // corner rounding (half the stroke)
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = r * 2
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.fill;
    final outline = Paint()
      ..color = Colors.white
      ..strokeWidth = r * 2
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final left in [r, w / 2 - r / 2]) {
      final right = left + w / 2 - r * 1.5;
      final tri = Path()
        ..moveTo(left, r)
        ..lineTo(right, h / 2)
        ..lineTo(left, h - r)
        ..close();
      canvas
        ..drawPath(tri, paint)
        ..drawPath(tri, outline);
    }
  }

  @override
  bool shouldRepaint(_FastForwardPainter old) => false;
}

class _Bouncing extends StatefulWidget {
  const _Bouncing({required this.child});

  final Widget child;

  @override
  State<_Bouncing> createState() => _BouncingState();
}

class _BouncingState extends State<_Bouncing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -6 * Curves.easeInOut.transform(_c.value)),
        child: child,
      ),
      child: widget.child,
    );
  }
}
