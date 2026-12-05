import 'package:material_ui/material_ui.dart';

/// Logo that flies between Login and Home thanks to the Hero.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Hero(
      tag: 'app-logo',
      child: Semantics(
        label: 'QuizRush logo',
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt, size: size, color: scheme.primary),
              Text(
                'QuizRush',
                style: TextStyle(
                  fontSize: size / 3,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
