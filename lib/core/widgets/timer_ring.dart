import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Circular countdown. The controller makes the arc shrink smoothly;
/// the number in the middle comes from the quiz controller's `secondsLeft`.
class TimerRing extends StatefulWidget {
  const TimerRing({
    super.key,
    required this.secondsLeft,
    required this.totalSeconds,
    required this.questionIndex,
    required this.running,
  });

  final int secondsLeft;
  final int totalSeconds;
  final int questionIndex;
  final bool running;

  @override
  State<TimerRing> createState() => _TimerRingState();
}

class _TimerRingState extends State<TimerRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.totalSeconds),
  );

  @override
  void initState() {
    super.initState();
    if (widget.running) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(TimerRing old) {
    super.didUpdateWidget(old);
    if (widget.questionIndex != old.questionIndex) {
      // New question: restart the ring from full.
      if (widget.running) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 0;
      }
    } else if (!widget.running && old.running) {
      _controller.stop();
    } else if (widget.running && !old.running) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final left = widget.secondsLeft;
    final color = left <= 5
        ? scheme.wrong
        : left <= 10
            ? scheme.streak
            : scheme.correct;

    return Semantics(
      label: '$left seconds left',
      excludeSemantics: true,
      child: SizedBox(
        width: 72,
        height: 72,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => CustomPaint(
            painter: _RingPainter(
              remaining: 1 - _controller.value,
              color: color,
              trackColor: scheme.surfaceContainerHighest,
            ),
            child: child,
          ),
          child: Center(
            child: Text(
              '$left',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: scheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.remaining,
    required this.color,
    required this.trackColor,
  });

  final double remaining; // 1 = full ring, 0 = empty
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, 0, 2 * math.pi, false, paint..color = trackColor);
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      2 * math.pi * remaining,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.remaining != remaining ||
      old.color != color ||
      old.trackColor != trackColor;
}
