import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  // ProviderScope stores the state of every Riverpod provider.
  // It must wrap the whole app, so any widget below can read providers.
  // Firebase.initializeApp() is added in stage 2C, after `flutterfire configure`.
  runApp(const ProviderScope(child: QuizRushApp()));
}
