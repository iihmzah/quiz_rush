import 'package:material_ui/material_ui.dart';

import '../features/categories/presentation/categories_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/quiz/presentation/quiz_screen.dart';
import '../features/results/presentation/results_screen.dart';
import '../features/scoreboard/presentation/scoreboard_screen.dart';
import 'auth_gate.dart';

/// Route names used with `Navigator.pushNamed`.
///
/// Keeping them in one place avoids typos in strings.
abstract final class Routes {
  static const login = '/';
  static const home = '/home';
  static const categories = '/categories';
  static const quiz = '/quiz';
  static const results = '/results';
  static const scoreboard = '/scoreboard';
}

/// Maps a route name to its screen. `settings` is passed through so
/// arguments and the route name stay available.
Route<dynamic> onGenerateRoute(RouteSettings settings) {
  final Widget screen = switch (settings.name) {
    Routes.login => const AuthGate(),
    Routes.home => const HomeScreen(),
    Routes.categories => const CategoriesScreen(),
    Routes.quiz => const QuizScreen(),
    Routes.results => const ResultsScreen(),
    Routes.scoreboard => const ScoreboardScreen(),
    _ => const AuthGate(), // unknown name: start over at the gate
  };
  return MaterialPageRoute<void>(settings: settings, builder: (_) => screen);
}
