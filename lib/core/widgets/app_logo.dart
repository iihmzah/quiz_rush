import 'package:material_ui/material_ui.dart';

/// Logo that flies from Home to Categories (and back) thanks to the Hero.
/// Login shares the tag but does not fly: AuthGate swaps Login and Home
/// inside one route.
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
          // FittedBox scales the logo to the box the Hero gives it, so it
          // shrinks smoothly in flight instead of jumping or overflowing.
          child: FittedBox(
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
      ),
    );
  }
}
