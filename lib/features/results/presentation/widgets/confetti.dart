import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// One confetti piece. Positions are fractions of the widget size (0..1),
/// so the same pieces work on any screen.
class ConfettiParticle {
  const ConfettiParticle({
    required this.x,
    required this.delay,
    required this.drift,
    required this.size,
    required this.spin,
    required this.color,
  });

  final double x; // start position, 0 = left edge, 1 = right edge
  final double delay; // fraction of the animation before it starts falling
  final double drift; // sideways movement while falling (fraction of width)
  final double size; // in logical pixels
  final double spin; // full turns while falling
  final Color color;
}

const _confettiColors = [
  Color(0xFF5B3DF5), // primary
  Color(0xFFFFB020), // streak amber
  Color(0xFF2EB872), // correct green
  Color(0xFFE5484D), // wrong red
];

/// Builds [count] pieces from a fixed [seed]: the same seed always gives
/// the same confetti, which keeps tests and screenshots repeatable.
List<ConfettiParticle> confettiParticles({int seed = 42, int count = 60}) {
  final random = Random(seed);
  return List.generate(
    count,
    (_) => ConfettiParticle(
      x: random.nextDouble(),
      delay: random.nextDouble() * 0.4,
      drift: (random.nextDouble() - 0.5) * 0.3,
      size: 6 + random.nextDouble() * 6,
      spin: 1 + random.nextDouble() * 2,
      color: _confettiColors[random.nextInt(_confettiColors.length)],
    ),
  );
}

/// Falling pieces of paper, played once (2 s) and then gone.
/// Purely decorative: ignores taps and is hidden from screen readers.
class Confetti extends StatefulWidget {
  const Confetti({super.key, this.seed = 42, this.count = 60});

  final int seed;
  final int count;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final List<ConfettiParticle> _particles = confettiParticles(
    seed: widget.seed,
    count: widget.count,
  );

  // forward() once, never repeat(): when it ends the ticker stops by itself.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_particles, _controller),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  // `repaint:` makes the painter redraw on every animation tick without
  // rebuilding any widget.
  _ConfettiPainter(this.particles, this.progress) : super(repaint: progress);

  final List<ConfettiParticle> particles;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t >= 1) return; // finished: nothing left on screen
    final paint = Paint();
    for (final p in particles) {
      // Each piece falls during its own window after its delay.
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local == 0) continue;
      // Start just above the top, end just below the bottom.
      final dx = (p.x + p.drift * local) * size.width;
      final dy = (-0.05 + 1.1 * local) * size.height;
      canvas
        ..save()
        ..translate(dx, dy)
        ..rotate(local * p.spin * 2 * pi);
      paint.color = p.color.withValues(alpha: 1 - local * 0.5);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size / 2),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) =>
      old.particles != particles || old.progress != progress;
}
