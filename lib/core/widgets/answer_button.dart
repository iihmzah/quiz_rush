import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// How an answer button looks. The quiz controller decides which one.
enum AnswerVisualState { idle, correct, wrong, dimmed }

/// One answer choice. Fades to green/red and shakes when it is wrong.
class AnswerButton extends StatefulWidget {
  const AnswerButton({
    super.key,
    required this.text,
    required this.index,
    required this.total,
    required this.state,
    this.onTap,
  });

  final String text;
  final int index;
  final int total;
  final AnswerVisualState state;
  final VoidCallback? onTap;

  @override
  State<AnswerButton> createState() => _AnswerButtonState();
}

class _AnswerButtonState extends State<AnswerButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(AnswerButton old) {
    super.didUpdateWidget(old);
    final becameWrong =
        widget.state == AnswerVisualState.wrong &&
        old.state != AnswerVisualState.wrong;
    // Reduced motion: colours still change, but no shake.
    if (becameWrong && !MediaQuery.disableAnimationsOf(context)) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  String get _suffix => switch (widget.state) {
    AnswerVisualState.correct => ', correct',
    AnswerVisualState.wrong => ', wrong',
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (widget.state) {
      AnswerVisualState.correct => (scheme.correct, onStatusColor),
      AnswerVisualState.wrong => (scheme.wrong, onStatusColor),
      _ => (scheme.surfaceContainerHighest, scheme.onSurface),
    };
    final icon = switch (widget.state) {
      AnswerVisualState.correct => Icons.check_circle,
      AnswerVisualState.wrong => Icons.cancel,
      _ => null,
    };
    final tappable =
        widget.state == AnswerVisualState.idle && widget.onTap != null;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          'Answer ${widget.index} of ${widget.total}: '
          '${widget.text}$_suffix',
      onTap: tappable ? widget.onTap : null,
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) {
          // Two sine waves (4 half-turns) = left-right-left-right, ±8 px.
          final dx = 8 * math.sin(_shake.value * 4 * math.pi);
          return Transform.translate(
            key: const Key('answer-shake'),
            offset: Offset(dx, 0),
            child: child,
          );
        },
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: widget.state == AnswerVisualState.dimmed ? 0.5 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(16),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: tappable ? widget.onTap : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.text,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: foreground,
                        ),
                      ),
                    ),
                    if (icon != null) Icon(icon, color: foreground),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
