import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/app/router.dart';
import 'package:quiz_rush/app/theme.dart';
import 'package:quiz_rush/core/network/request_throttle.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overrides every widget test needs. Async because SharedPreferences loads
/// asynchronously; call it in the test body (inside runAsync is not needed).
Future<List<Override>> baseOverrides([
  List<Override> extra = const [],
  Map<String, Object> prefsValues = const {},
]) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    // A real throttle leaves a 5 s timer pending and fails widget tests.
    requestThrottleProvider.overrideWithValue(
      RequestThrottle(minInterval: Duration.zero),
    ),
    ...extra,
  ];
}

/// Wraps a single screen with providers, themes and the app's routes.
Future<Widget> testApp(
  Widget child, {
  List<Override> overrides = const [],
  Map<String, Object> prefsValues = const {},
}) async {
  return ProviderScope(
    retry: (_, _) => null, // no automatic retries: errors show immediately
    overrides: await baseOverrides(overrides, prefsValues),
    child: MaterialApp(
      theme: lightTheme(),
      darkTheme: darkTheme(),
      onGenerateRoute: onGenerateRoute,
      home: child,
    ),
  );
}

/// Full app flow starting at [Routes.login] (the AuthGate), for navigation tests.
Future<Widget> testRoutedApp({
  List<Override> overrides = const [],
  Map<String, Object> prefsValues = const {},
}) async {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: await baseOverrides(overrides, prefsValues),
    child: MaterialApp(
      theme: lightTheme(),
      darkTheme: darkTheme(),
      initialRoute: Routes.login,
      onGenerateRoute: onGenerateRoute,
    ),
  );
}
