/// Route names used with `Navigator.pushNamed`.
///
/// Keeping them in one place avoids typos in strings. Task 9 adds the
/// `onGenerateRoute` function that maps these names to screens.
abstract final class Routes {
  static const login = '/';
  static const home = '/home';
  static const categories = '/categories';
  static const quiz = '/quiz';
  static const results = '/results';
  static const scoreboard = '/scoreboard';
}
