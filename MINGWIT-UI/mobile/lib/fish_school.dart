import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flutter/scheduler.dart';

// ------------------------------------------------------------

// MOTION HELPERS

/// Turns an overall progress [v] into 0..1 for the window [a]..[b].

double _seg(double v, double a, double b) =>
    ((v - a) / (b - a)).clamp(0.0, 1.0).toDouble();

/// Gentle smoothstep, used inside the physics.

double _smooth(double x) {
  final c = x.clamp(0.0, 1.0).toDouble();

  return c * c * (3 - 2 * c);
}

// ------------------------------------------------------------

// FEEL SETTINGS (tune these)

const double _holdBlock = 0.6;

const double _expandTime = 1.4;

const double _holdVortex = 0.7;

const double _collapseTime = 1.4;

const double _period = _holdBlock + _expandTime + _holdVortex + _collapseTime;

const int _n = 13; // fish per side (13 x 13 = 169)

const double _dMax = 0.5; // spread of per-fish delays

const double _stiffness = 15; // spring strength (higher = snappier)

const double _dampingRatio = 0.42; // lower = more flowing overshoot

const double _swirl = 38.0;

// How far apart the fish sit. 1.0 = the old layout; bigger = more scattered.

// It is automatically limited so the school never runs off the screen.

const double _spread = 1.6;

// true = the spread is reduced on small screens so no fish leave the screen.

// Set to false to always use the full _spread above (fish may drift off the edges).

const bool _keepOnScreen = true;

const double _wind = 15.0;

// Use true while testing if the fish show up as empty boxes: draws vector fish instead.

const bool _useVectorFish = false;

// The hieroglyph fish glyphs face LEFT. If your fish swim backwards, set this to 0.

const double _glyphHeadingOffset = math.pi;

// ------------------------------------------------------------

// PARTICLES

class Dash {
  Dash(this.u, this.v, this.r1, this.r2, this.r3, this.xn)
    : k = _stiffness * (0.7 + 0.6 * r3);

  final double u, v;

  final double r1, r2, r3;

  final double xn;

  final double k;

  double x = 0, y = 0; // current position

  double px0 = 0,
      py0 = 0; // previous position (for smooth drawing between steps)

  double vx = 0, vy = 0;

  double p = 0;

  double hx = 1, hy = 0; // smoothed heading (unit vector)

  double ang = 0;

  int get glyph => math.min(2, (r1 * 3).floor());

  int get depth => (r2 * 1000).floor() % 3;
}

List<Dash> _buildDashes() {
  final rnd = math.Random(11);

  final half = (_n - 1) / 2;

  final list = <Dash>[];

  for (var i = 0; i < _n; i++) {
    for (var j = 0; j < _n; j++) {
      list.add(
        Dash(
          i - half,
          j - half,
          rnd.nextDouble(),
          rnd.nextDouble(),

          rnd.nextDouble(),
          i / (_n - 1),
        ),
      );
    }
  }

  return list;
}

// ------------------------------------------------------------

// SWARM PHYSICS (fixed timestep)

class Swarm {
  static const double _h = 1 / 120; // physics step, seconds

  final List<Dash> dashes = _buildDashes();

  bool _ready = false;

  bool _cycling = false;

  double _acc = 0;

  double _spread = 1;

  double _time = 0;

  double _cycleTime = 0;

  double opacity = 0;

  double lift = 0;

  double introScale = 1;

  double g = 0;

  double blend = 0; // 0..1: how far we are between two physics steps

  double glyphScale = 1;

  double get time => _time;

  void startCycle() {
    _cycling = true;

    _cycleTime = 0;
  }

  void advance(double dt, double sV, double spread) {
    glyphScale = sV / 16;

    _spread = spread;

    if (!_ready) _init(sV);

    _acc += dt;

    while (_acc >= _h) {
      _step(_h, sV);

      _acc -= _h;
    }

    blend = _acc / _h;
  }

  void _init(double sV) {
    final sC = sV * 0.34 * _spread;

    final bx = sV * _n * 0.10 * _spread;

    for (final d in dashes) {
      d.x = d.u * sC + bx;

      d.y = d.v * sC;

      d.px0 = d.x;

      d.py0 = d.y;

      final a = -0.45 + (d.r2 - 0.5) * 0.7;

      d.hx = math.cos(a);

      d.hy = math.sin(a);

      d.ang = a;
    }

    _ready = true;
  }

  void _step(double h, double sV) {
    _time += h;

    if (_cycling) _cycleTime += h;

    final sp = _spread;

    final sC = sV * 0.34;

    final bx = sV * _n * 0.10 * sp;

    final c = _cycleTime % _period;

    const t1 = _holdBlock;

    const t2 = t1 + _expandTime;

    const t3 = t2 + _holdVortex;

    final rotBase = 0.10 * math.sin(_time * 0.9);

    final maxR = (_n - 1) / 2 * 1.4142;

    final headingEase = 1 - math.exp(-h * 10.0);

    var sumP = 0.0;

    for (final d in dashes) {
      // 1) where does this fish belong right now?

      double p;

      final slow = d.r3 > 0.75 ? 0.12 : 0.0;

      if (c < t1) {
        p = 0;
      } else if (c < t2) {
        final e = (c - t1) / _expandTime;

        final delay = _dMax * (0.7 * (1 - d.xn) + 0.3 * d.r1) + slow;

        p = _smooth((e - delay) / (1 - _dMax - 0.12));
      } else if (c < t3) {
        p = 1;
      } else {
        final e = (c - t3) / _collapseTime;

        final rn = math.sqrt(d.u * d.u + d.v * d.v) / maxR;

        final delay =
            _dMax * (0.55 * rn + 0.25 * (1 - d.xn) + 0.2 * d.r2) + slow;

        p = 1 - _smooth((e - delay) / (1 - _dMax - 0.12));
      }

      d.p = p;

      sumP += p;

      // 2) its home spot

      final k = (sC + (sV - sC) * p) * sp;

      final rotg = rotBase * p;

      final cg = math.cos(rotg);

      final sg = math.sin(rotg);

      final ux = d.u * k;

      final vy = d.v * k;

      final tx = ux * cg - vy * sg + bx * (1 - p);

      final ty = ux * sg + vy * cg;

      // 3) forces: spring + friction, swirl, wind

      final kk = d.k;

      final damping = 2 * math.sqrt(kk) * _dampingRatio;

      var ax = -kk * (d.x - tx) - damping * d.vx;

      var ay = -kk * (d.y - ty) - damping * d.vy;

      final m = math.sin(math.pi * p);

      final rl = math.sqrt(d.x * d.x + d.y * d.y) + 1.0;

      ax += (-d.y / rl) * sV * sp * _swirl * m;

      ay += (d.x / rl) * sV * sp * _swirl * m;

      ax +=
          math.sin(d.y * 0.05 + _time * 2.2 + d.r1 * 6.283) *
          sV *
          sp *
          _wind *
          m;

      ay +=
          math.cos(d.x * 0.05 - _time * 1.8 + d.r2 * 6.283) *
          sV *
          sp *
          _wind *
          m;

      d.px0 = d.x;

      d.py0 = d.y;

      d.vx += ax * h;

      d.vy += ay * h;

      d.x += d.vx * h;

      d.y += d.vy * h;

      // 4) heading: blend "resting direction" with "direction of travel",

      //    then ease toward it. Using vectors means no sudden 180 degree flips.

      final speed = math.sqrt(d.vx * d.vx + d.vy * d.vy);

      final blockA = -0.45 + (d.r2 - 0.5) * 0.7;

      final tangentA = math.atan2(d.v, d.u) + math.pi / 2 + rotg;

      final restX = math.cos(blockA) * (1 - p) + math.cos(tangentA) * p;

      final restY = math.sin(blockA) * (1 - p) + math.sin(tangentA) * p;

      final follow = _smooth(speed / (sV * sp * 3.2)) * 0.85;

      final inv = speed > 0.001 ? 1 / speed : 0.0;

      var wantX = restX * (1 - follow) + d.vx * inv * follow;

      var wantY = restY * (1 - follow) + d.vy * inv * follow;

      final wl = math.sqrt(wantX * wantX + wantY * wantY);

      if (wl > 1e-4) {
        wantX /= wl;

        wantY /= wl;
      } else {
        wantX = d.hx;

        wantY = d.hy;
      }

      d.hx += (wantX - d.hx) * headingEase;

      d.hy += (wantY - d.hy) * headingEase;

      final hl = math.sqrt(d.hx * d.hx + d.hy * d.hy);

      if (hl > 1e-4) {
        d.hx /= hl;

        d.hy /= hl;
      } else {
        d.hx = wantX;

        d.hy = wantY;
      }

      d.ang = math.atan2(d.hy, d.hx);
    }

    g = sumP / dashes.length;
  }
}

// ------------------------------------------------------------

// FISH PAINTER (glyphs are laid out once and reused)

const List<String> _fishSymbols = ['𓆝', '𓆟', '𓆞'];

const List<double> _depthAlpha = [1.0, 0.72, 0.5];

List<List<TextPainter>> _buildGlyphPainters() {
  return [
    for (final a in _depthAlpha)
      [
        for (final s in _fishSymbols)
          TextPainter(
            text: TextSpan(
              text: s,

              style: TextStyle(
                // The bundled font that contains the fish. Declared in pubspec.yaml.
                fontFamily: 'NotoSansEgyptianHieroglyphs',

                fontSize: 16,

                color: Color.fromRGBO(139, 169, 213, a),

                fontFamilyFallback: const [
                  'Segoe UI Historic',

                  'Noto Sans Egyptian Hieroglyphs',

                  'serif',
                ],
              ),
            ),

            textDirection: TextDirection.ltr,
          )..layout(),
      ],
  ];
}

// The hieroglyph font can arrive a moment AFTER the first frame (common in Chrome),

// so the cached glyphs are rebuilt every so often instead of only once.

// This is only 15 small text objects, far cheaper than before.

List<List<TextPainter>> _glyphPainters = _buildGlyphPainters();

double _glyphStamp = 0;

void _refreshGlyphs(double now) {
  final every = now < 12 ? 0.25 : 1.5;

  if (now - _glyphStamp < every) return;

  final old = _glyphPainters;

  _glyphPainters = _buildGlyphPainters();

  _glyphStamp = now;

  for (final row in old) {
    for (final tp in row) {
      tp.dispose();
    }
  }
}

class SwarmPainter extends CustomPainter {
  SwarmPainter(this.swarm, Listenable repaint) : super(repaint: repaint);

  final Swarm swarm;

  @override
  void paint(Canvas canvas, Size size) {
    if (swarm.opacity <= 0.01) return;

    _refreshGlyphs(swarm.time);

    final cx = size.width / 2;

    final cy = size.height * (0.50 - 0.06 * swarm.lift);

    final alpha = (swarm.opacity * (0.95 - 0.40 * swarm.g))
        .clamp(0.0, 1.0)
        .toDouble();

    canvas.save();

    canvas.translate(cx, cy);

    canvas.scale(swarm.introScale);

    // One transparency layer for the whole school (cheaper than one per fish).

    canvas.saveLayer(
      Rect.fromCenter(
        center: Offset.zero,

        width: size.width * 1.6,

        height: size.height * 1.2,
      ),

      Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
    );

    final vectorPaint = Paint()..color = const Color(0xFF8BA9D5);

    for (final d in swarm.dashes) {
      final x = d.px0 + (d.x - d.px0) * swarm.blend;

      final y = d.py0 + (d.y - d.py0) * swarm.blend;

      final scale = (0.85 + d.r2 * 0.35) * swarm.glyphScale;

      canvas.save();

      canvas.translate(x, y);

      if (_useVectorFish) {
        canvas.rotate(d.ang);

        final s = 5.0 * scale;

        final wiggle = math.sin(swarm.time * 9 + d.r1 * 6.283) * 0.45 * s;

        final tail = Path()
          ..moveTo(-s * 0.8, 0)
          ..lineTo(-s * 1.9, -s * 0.7 + wiggle)
          ..lineTo(-s * 1.9, s * 0.7 + wiggle)
          ..close();

        final body = Path()
          ..moveTo(s * 1.5, 0)
          ..quadraticBezierTo(0, -s * 0.85, -s, 0)
          ..quadraticBezierTo(0, s * 0.85, s * 1.5, 0)
          ..close();

        canvas.drawPath(tail, vectorPaint);

        canvas.drawPath(body, vectorPaint);
      } else {
        canvas.rotate(d.ang + _glyphHeadingOffset);

        canvas.scale(scale);

        final tp = _glyphPainters[d.depth][d.glyph];

        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      }

      canvas.restore();
    }

    canvas.restore(); // layer

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SwarmPainter oldDelegate) => true;
}

// ------------------------------------------------------------

// ROOT SCREEN

class FishSchool extends StatefulWidget {
  const FishSchool({super.key});

  @override
  State<FishSchool> createState() => _FishSchoolState();
}

class _FishSchoolState extends State<FishSchool> with TickerProviderStateMixin {
  late final AnimationController _intro;

  late final Ticker _ticker;

  final ValueNotifier<int> _frame = ValueNotifier<int>(0);

  final Swarm _swarm = Swarm();

  Size _size = Size.zero;

  Duration _last = Duration.zero;

  bool _cycling = false;

  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();

    _reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;

    _intro = AnimationController(
      vsync: this,

      duration: const Duration(milliseconds: 3800),
    );

    if (_reduceMotion) {
      _intro.value = 1.0;
    } else {
      _intro.forward();
    }

    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_size == Size.zero) return;

    final dt = math.min(0.05, (elapsed - _last).inMicroseconds / 1e6);

    _last = elapsed;

    final v = _intro.value;

    // the school appears halfway through the intro and starts its cycle

    if (!_cycling && !_reduceMotion && v >= 0.46) {
      _cycling = true;

      _swarm.startCycle();
    }

    final base = math.min(_size.width, _size.height * 1.4);

    final sV = (base * 0.72 / _n).clamp(8.0, 18.0).toDouble();

    _swarm.opacity = Curves.easeOutCubic.transform(_seg(v, 0.46, 0.72));

    _swarm.introScale =
        0.80 + 0.20 * Curves.easeOutCubic.transform(_seg(v, 0.46, 0.82));

    _swarm.lift = Curves.easeInOutCubic.transform(_seg(v, 0.70, 1.0));

    // keep the whole school inside the screen (the 1.3 allows for the swirl overshoot)

    final halfCells = (_n - 1) / 2;

    final fitW = (_size.width * 0.50) / (halfCells * sV * 1.3);

    final fitH = (_size.height * 0.25) / (halfCells * sV * 1.3);

    final spread = _keepOnScreen
        ? math.max(1.0, math.min(_spread, math.min(fitW, fitH)))
        : _spread;

    _swarm.advance(dt, sV, spread);

    _frame.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();

    _intro.dispose();

    _frame.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        _size = Size(c.maxWidth, c.maxHeight);

        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: SwarmPainter(_swarm, _frame)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
