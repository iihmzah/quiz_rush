import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load local storage once, before the first frame; providers read it sync.
  final prefs = await SharedPreferences.getInstance();
  // Connect to the Firebase project; options come from `flutterfire configure`.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // ProviderScope stores the state of every Riverpod provider.
  runApp(
    ProviderScope(
      // Riverpod 3 retries failed providers automatically; that would break
      // Open Trivia DB's limit of 1 request per 5 seconds, so turn it off.
      retry: (_, _) => null,
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const QuizRushApp(),
    ),
  );
}
