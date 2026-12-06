import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/request_throttle.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/categories/data/categories_api.dart';
import '../features/quiz/data/session_token_store.dart';
import '../features/quiz/data/trivia_api.dart';
import '../features/results/data/best_scores_local.dart';
import '../features/scoreboard/data/firestore_scoreboard_repository.dart';
import '../features/scoreboard/data/scoreboard_repository.dart';

// Shared infrastructure. Features read these instead of creating their own
// objects, so tests can swap any of them with `overrideWithValue`.

/// SharedPreferences needs `await getInstance()`, which a Provider can't do.
/// main() loads it once and overrides this provider with the instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'Override sharedPreferencesProvider in main() / tests',
  ),
);

/// One HTTP client for the whole app, closed when the app shuts down.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// ONE throttle shared by every Open Trivia DB call (max 1 request / 5 s).
final requestThrottleProvider = Provider<RequestThrottle>(
  (ref) => RequestThrottle(),
);

final sessionTokenStoreProvider = Provider<SessionTokenStore>(
  (ref) => SessionTokenStore(ref.watch(sharedPreferencesProvider)),
);

final triviaApiProvider = Provider<TriviaApi>(
  (ref) => TriviaApi(
    ref.watch(httpClientProvider),
    ref.watch(requestThrottleProvider),
    ref.watch(sessionTokenStoreProvider),
  ),
);

final categoriesApiProvider = Provider<CategoriesApi>(
  (ref) => CategoriesApi(
    ref.watch(httpClientProvider),
    ref.watch(requestThrottleProvider),
  ),
);

final bestScoresStoreProvider = Provider<BestScoresStore>(
  (ref) => BestScoresStore(ref.watch(sharedPreferencesProvider)),
);

// Real Firebase backends. Tests override both with the InMemory* fakes
// (see test/helpers/test_app.dart), so no test ever needs a network.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) =>
      FirebaseAuthRepository(FirebaseAuth.instance, FirebaseFirestore.instance),
);

final scoreboardRepositoryProvider = Provider<ScoreboardRepository>(
  (ref) => FirestoreScoreboardRepository(FirebaseFirestore.instance),
);
