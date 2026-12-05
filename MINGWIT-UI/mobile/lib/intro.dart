import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'wordmark_paths.dart';

const launchCharcoal = Color(0xff272824);
const launchPeach = Color(0xffd6b38c);

/// Lives only in the root launch gate, never on the navigation stack.
class LaunchIntro extends StatefulWidget {
  final VoidCallback onComplete;
  final bool waiting;
  final String? error;
  final VoidCallback onRetry;
  const LaunchIntro({
    super.key,
    required this.onComplete,
    required this.onRetry,
    this.waiting = false,
    this.error,
  });

  @override
  State<LaunchIntro> createState() => _LaunchIntroState();
}

class _LaunchIntroState extends State<LaunchIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    _clock.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onComplete();
    });
    _clock.forward();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    builder: (context, _) {
      final seconds = _clock.value * 4;
      final light = seconds >= 2.5;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Color.lerp(
                launchCharcoal,
                launchPeach,
                Curves.easeInOutCubic.transform(
                  ((seconds - 1) / 2.5).clamp(0, 1),
                ),
              ),
              systemNavigationBarDividerColor: Colors.transparent,
            ),
        child: Scaffold(
          backgroundColor: launchCharcoal,
          body: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: Semantics(
                  label: 'MNJWIT',
                  image: true,
                  child: CustomPaint(painter: WordmarkPainter(seconds)),
                ),
              ),
              if (widget.waiting || widget.error != null)
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 48,
                  child: SafeArea(
                    top: false,
                    child: Column(
                      children: [
                        if (widget.error != null) ...[
                          Text(
                            widget.error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xff272824)),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: widget.onRetry,
                            child: const Text('Try again'),
                          ),
                        ] else ...[
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xff2f4b29),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text('Checking your session…'),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class WordmarkPainter extends CustomPainter {
  final double seconds;
  WordmarkPainter(this.seconds);
  double phase(double start, double duration) =>
      ((seconds - start) / duration).clamp(0, 1);

  @override
  void paint(Canvas canvas, Size size) {
    final background = Curves.easeInOutCubic.transform(phase(1, 2.5));
    canvas.drawColor(
      Color.lerp(launchCharcoal, launchPeach, background)!,
      BlendMode.src,
    );
    // Match the reference's 44% portrait width, with a cap on wide displays.
    final scale = math.min(size.width * .44 / 468, size.height * .26 / 142);
    canvas.translate(
      size.width / 2 - 234 * scale,
      size.height / 2 - 71 * scale,
    );
    canvas.scale(scale);
    final slide = Curves.easeInOutCubic.transform(phase(1, 1));
    final fade = Curves.easeInOut.transform(phase(0, 1));
    for (final shape in wordmarkShapes) {
      canvas.save();
      final left = shape.group == 'mnj';
      if (left) {
        canvas.translate(114 * (1 - slide), 0);
      } else {
        canvas.translate(70 * (1 - slide), 0);
      }
      if (shape.group == 'dot') {
        final t = phase(2, .5);
        final sway = math.sin(t * math.pi * 4) * math.sin(t * math.pi) * .11;
        canvas.translate(374, 28);
        canvas.rotate(sway);
        canvas.translate(-374, -28);
      }
      canvas.drawPath(
        shape.path,
        Paint()..color = shape.color.withValues(alpha: left ? fade : slide),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(WordmarkPainter oldDelegate) =>
      seconds != oldDelegate.seconds;
}
