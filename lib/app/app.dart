import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Root widget of QuizRush.
///
/// The home screen and routes are placeholders until Task 9.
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
      home: const Scaffold(
        body: Center(child: Text('QuizRush')),
      ),
    );
  }
}
