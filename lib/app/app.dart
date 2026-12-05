import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme.dart';

/// Root widget of QuizRush: themes plus named routes starting at the AuthGate.
class QuizRushApp extends StatelessWidget {
  const QuizRushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QuizRush',
      debugShowCheckedModeBanner: false,
      theme: lightTheme(),
      darkTheme: darkTheme(),
      themeMode: ThemeMode.system,
      initialRoute: Routes.login,
      onGenerateRoute: onGenerateRoute,
    );
  }
}
