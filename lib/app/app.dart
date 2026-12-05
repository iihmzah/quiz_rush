import 'package:material_ui/material_ui.dart';

/// Root widget of QuizRush.
///
/// Theme and router are placeholders until stage 2A.
class QuizRushApp extends StatelessWidget {
  const QuizRushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QuizRush',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple),
      home: const Scaffold(
        body: Center(child: Text('QuizRush')),
      ),
    );
  }
}
