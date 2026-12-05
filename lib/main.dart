import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load local storage once, before the first frame; providers read it sync.
  final prefs = await SharedPreferences.getInstance();
  // ProviderScope stores the state of every Riverpod provider.
  // Firebase.initializeApp() is added in stage 2C, after `flutterfire configure`.
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const QuizRushApp(),
    ),
  );
}
