# QuizRush — Full Build Implementation Plan (stages 1B → 3C)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the stage-1C scaffold into the finished QuizRush app (timed Open Trivia DB rounds, streak scoring, Firebase Auth + Firestore scoreboard, animations), with tests, release APK and all course documents.

**Architecture:** Feature-first folders (`lib/features/<feature>/{data,domain,presentation}`). Domain = immutable plain-Dart models and pure rules. Data = repositories returning `Result<T>` with user-facing error messages. Presentation = Riverpod 3 `Notifier`/`FutureProvider`/`StreamProvider` + screens that only read providers and forward taps. Firebase sits behind `AuthRepository`/`ScoreboardRepository` interfaces, so everything except the final hookup is built and tested with in-memory implementations.

**Tech Stack:** Flutter 3.50.2 / Dart 3.14, `material_ui`, `flutter_riverpod` 3.5 (no codegen), `http` 1.6, `shared_preferences`, `firebase_core`/`firebase_auth`/`cloud_firestore`, dev: `flutter_test`, `fake_async`, `flutter_launcher_icons`, `flutter_native_splash`.

**Spec:** `CLAUDE.md` (rules), `QuizRush — Project Proposal (Stage 1A).pdf` (features/backlog), `docs/data_model.md` (models).

## Global Constraints

- Flutter is not on PATH in Claude sessions: prefix commands with `$env:Path = "C:\Users\hahar\flutter\bin;$env:Path";` (PowerShell) or `export PATH="/c/Users/hahar/flutter/bin:$PATH";` (bash).
- Import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Riverpod: no code generation. `ProviderScope(retry: (_, __) => null, ...)` in `main.dart` and `ProviderContainer.test(retry: (_, __) => null)` in tests — Riverpod 3 auto-retries failed providers by default, which would break the Open Trivia DB rate limit.
- Open Trivia DB: questions `https://opentdb.com/api.php?amount=10&category={id}&difficulty={easy|medium|hard}&type=multiple&encode=url3986&token={token}`; categories `https://opentdb.com/api_category.php`; token `https://opentdb.com/api_token.php?command=request`, reset `...?command=reset&token={token}`.
- `response_code`: 0 ok, 1 no results, 2 invalid param, 3 token not found (request new token), 4 token empty (reset token), 5 rate limit. 3/4 recover **once** then give up — never loop.
- At most 1 Open Trivia DB request per 5 s, enforced in one shared `RequestThrottle`.
- 10 questions per round, 15 s per question, timeout = wrong answer (secondsLeft 0, streak reset).
- Points for a correct answer: `10 + secondsLeft`; if this answer makes the streak ≥ 3, `((10 + secondsLeft) * 1.5).floor()`. Wrong/timeout = 0 and streak = 0.
- Show correct answer for exactly 1 s after a choice/timeout, then animate to the next question.
- Answers shuffled once, when the DTO becomes a `Question` (injectable `Random`), never in widgets.
- No business logic in widgets. Every repository returns `Result<T>`; error text is user-facing.
- No secrets in code; Firebase config comes only from `flutterfire configure`.
- Before every commit: `flutter analyze` → "No issues found!" and `flutter test` → "All tests passed!". Commit + `git push` after each task, message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Code comments: explain non-obvious decisions in 1–2 lines (owner is a beginner). Readable over clever.
- Navigation: plain `Navigator` named routes (no extra router package). Font: Roboto (Flutter default, no font assets).
- Palette (light): primary `#5B3DF5`, secondary/streak `#FFB020`, correct `#2EB872`, wrong `#E5484D`, surface `#F7F6FB`. Dark: `ColorScheme.fromSeed(seedColor: #5B3DF5, brightness: dark)` + same correct/wrong/streak. `ThemeMode.system`.

## Review Focus

1. **Release APK without internet** — `flutter create` puts `INTERNET` only in debug/profile manifests; release would fail every request. Task 13 adds it and a test that reads `android/app/src/main/AndroidManifest.xml`.
2. **Rapid taps / retry spam** — Start pressed twice or Retry hammered must still send ≤ 1 request per 5 s. Task 4 tests two back-to-back `TriviaApi` calls wait ≥ 5 s in `fakeAsync`.
3. **Double answer** — tapping during the 1 s reveal, or after timeout, must not score twice or skip a question. Task 7 tests it.
4. **Leaving mid-round** — back button during a question must cancel timers (no ticks after dispose, no exceptions); starting a new round resets everything. Task 7 tests dispose + restart.
5. **Unhappy API paths** — offline (`SocketException`), code 1 for a niche category/difficulty, code 4 exhausted token: friendly message, one recovery attempt, then stop. Task 4 counts `MockClient` calls.

---

### Task 1: Stage 1B — design document

**Files:** Create `docs/design.md`.

- [ ] **Step 1:** Write `docs/design.md` with: ASCII wireframe for each screen (Login, Home, Categories, Quiz, Results, Scoreboard) showing every element later tasks build; Mermaid `flowchart` of navigation (Login→Home; Home→Categories→Quiz→Results; Results→Quiz(play again)/Scoreboard/Home; Home→Scoreboard; Home→Login on sign-out); palette table with the hex values from Global Constraints + contrast note; typography scale (Roboto: display 36/w800 score, title 22/w700, body 16, label 14/w600); animation list (timer ring, answer colour + shake, progress bar, question slide, Hero logo Login↔Home and score chip Quiz→Results, results count-up + confetti, reduced-motion fallback).
- [ ] **Step 2:** Commit + push: `docs: add stage 1B design (wireframes, navigation, palette, fonts)`.

### Task 2: Core + domain models

**Files:** Create `lib/core/errors/result.dart`, modify `lib/core/errors/failure.dart`, `lib/core/utils/html_decode.dart`, `lib/app/constants.dart`, `lib/features/quiz/domain/difficulty.dart`, `lib/features/categories/domain/category.dart`, `lib/features/quiz/domain/question.dart`. Tests: `test/core/...`, `test/features/<feature>/domain/...` mirroring lib.

**Interfaces (produces):**
- `sealed class Result<T>`; `final class Ok<T>(T value)`; `final class Err<T>(String message)` — `result.dart`.
- `class UserFacingException implements Exception { final String message; }` — `failure.dart` (thrown by providers so `AsyncError.error` carries the text).
- `String decodeTriviaText(String encoded)` → `Uri.decodeComponent` — `html_decode.dart`.
- `constants.dart`: `const questionsPerRound = 10; const secondsPerQuestion = 15; const feedbackDuration = Duration(seconds: 1); const apiMinInterval = Duration(seconds: 5); const streakThreshold = 3; const streakMultiplier = 1.5; const scoreboardLimit = 20;` and the Open Trivia DB base URLs.
- `enum Difficulty { easy, medium, hard }` with `String get label` ("Easy"…). `.name` is the API value.
- `class Category { final int id; final String name; }` with `==`/`hashCode`.
- `class Question { text, correctAnswer, incorrectAnswers, answers, difficulty, categoryName; bool isCorrect(String answer); }` — `answers` is an unmodifiable list.

- [ ] **Step 1: Failing tests:** `decodeTriviaText('What%20is%20%22Pi%22%3F') == 'What is "Pi"?'`; `Ok(3)` pattern-matches in a `switch`; `Category(9,'General') == Category(9,'General')`; `Question.isCorrect` true only for `correctAnswer`; `answers` throws on `.add`; `Difficulty.medium.name == 'medium'`, `.label == 'Medium'`.
- [ ] **Step 2:** Run `flutter test test/core test/features` → FAIL (missing symbols).
- [ ] **Step 3:** Implement the interfaces above.
- [ ] **Step 4:** Run → PASS; `flutter analyze` clean.
- [ ] **Step 5:** Commit + push: `feat(domain): add Result, decoding, Category, Question, Difficulty`.

### Task 3: Scoring + QuizRound rules

**Files:** `lib/features/quiz/domain/scoring.dart`, `lib/features/quiz/domain/quiz_round.dart`; tests mirror.

**Interfaces (produces):**
- `int pointsFor({required bool correct, required int secondsLeft, required int newStreak})`.
- `class QuizRound` (immutable, `copyWith`): `category`, `difficulty`, `questions`, `currentIndex`, `score`, `streak`, `bestStreak`, `correctCount`; getters `Question get currentQuestion`, `bool get isLastQuestion`, `double get accuracy` (`correctCount / questions.length`); `factory QuizRound.start({required Category category, required Difficulty difficulty, required List<Question> questions})`; `({QuizRound round, int points, bool correct}) recordAnswer({required String? answer, required int secondsLeft})` (`answer == null` = timeout); `QuizRound advance()`.

- [ ] **Step 1: Failing tests:** `pointsFor(correct:true, secondsLeft:7, newStreak:1) == 17`; `newStreak:3, secondsLeft:7 → 25`; `newStreak:3, secondsLeft:0 → 15`; wrong → 0. Round: three correct answers at 10 s left → scores 20, 20, 30, streak 3, bestStreak 3; then timeout → streak 0, bestStreak 3, score unchanged; `accuracy` 0.75 after 3/4; `advance()` increments index; `isLastQuestion` on index 9.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS; analyze clean.
- [ ] **Step 5:** Commit + push: `feat(quiz): add scoring and QuizRound rules`.

### Task 4: Open Trivia DB client

**Files:** `lib/core/network/request_throttle.dart` (new), `lib/features/quiz/data/{session_token_store,question_dto,trivia_api}.dart`, `lib/features/categories/data/{category_dto,categories_api}.dart`; tests mirror. Add dev dep `fake_async`.

**Interfaces (produces):**
- `class RequestThrottle { RequestThrottle({Duration minInterval = apiMinInterval}); Future<T> run<T>(Future<T> Function() request); }` — serialises calls; waits until `minInterval` since the previous request *started*. Uses `Future.delayed`, so `fakeAsync` controls it.
- `class SessionTokenStore { SessionTokenStore(SharedPreferences prefs); String? read(); Future<void> save(String token); Future<void> clear(); }` key `opentdb_token`.
- `Question questionFromJson(Map<String, dynamic> json, Random random)` — decodes every string, shuffles `answers` once with `random`.
- `List<Category> categoriesFromJson(Map<String, dynamic> json)` — sorted by name.
- `class CategoriesApi { CategoriesApi(http.Client, RequestThrottle); Future<Result<List<Category>>> fetchCategories(); }` (caches the first successful list in memory).
- `class TriviaApi { TriviaApi(http.Client, RequestThrottle, SessionTokenStore, {Random? random}); Future<Result<List<Question>>> fetchQuestions({required Category category, required Difficulty difficulty}); }`.
- User-facing messages (exact): offline/timeout → "No internet connection. Check your connection and try again."; code 1 → "Not enough questions for this category and difficulty. Try another combination."; code 2 / bad JSON / non-200 → "Something went wrong loading questions. Please try again."; code 5 → "The quiz server is busy. Wait a few seconds and try again."
- Token flow: no stored token → request one first. Code 3 → clear, request new token, retry once. Code 4 → call reset, retry once. Second failure → the matching message above. All requests go through the throttle; `http.get` gets a 10 s `.timeout`.

- [ ] **Step 1: Failing tests (`MockClient` from `package:http/testing.dart`, `SharedPreferences.setMockInitialValues({})`):** decode + shuffle with `Random(1)` keeps all 4 answers, correct one included, deterministic order; categories sorted; happy path saves token and returns 10 questions with request URL containing `encode=url3986`, `category=9`, `difficulty=easy`, `token=`; code 1 → `Err` with code-1 text; code 4 → exactly one reset call then retry → `Ok`; code 4 twice → `Err` and total calls == token+questions+reset+questions (no loop); code 3 → new token requested once; `SocketException` → offline text; throttle: two `run` calls inside `fakeAsync` — second request starts only after `elapse(Duration(seconds: 5))`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS; analyze clean.
- [ ] **Step 5:** Commit + push: `feat(api): add Open Trivia DB client with token, throttle and error mapping`.

### Task 5: Local best scores

**Files:** `lib/features/results/data/best_scores_local.dart`; test mirror.

**Interfaces:** `class BestScoresStore { BestScoresStore(SharedPreferences); int bestFor(int categoryId, Difficulty d); int get overallBest; Future<bool> saveIfBest(int categoryId, Difficulty d, int score); }` — keys `best_{categoryId}_{difficulty}` and `best_overall`; returns `true` when a new best was stored.

- [ ] **Step 1: Failing tests:** empty → 0; save 120 → true, bestFor 120, overall 120; save 90 → false, still 120; different category tracked separately; overall is max across categories.
- [ ] **Steps 2–4:** FAIL → implement → PASS, analyze clean.
- [ ] **Step 5:** Commit + push: `feat(results): store best scores offline`.

### Task 6: Auth + scoreboard data layer (Firebase-ready, no config needed)

**Files:** `lib/features/auth/domain/user_profile.dart`, `lib/features/auth/data/{auth_repository,firebase_auth_repository,in_memory_auth_repository,auth_error_messages}.dart`, `lib/features/scoreboard/domain/score_entry.dart`, `lib/features/scoreboard/data/{scoreboard_repository,firestore_scoreboard_repository,in_memory_scoreboard_repository}.dart`; root `firestore.rules`, `firestore.indexes.json`; tests mirror. Update `docs/data_model.md` (`UserProfile` loses `bestScore` — best scores live in `BestScoresStore`; note it).

**Interfaces (produces):**
- `class UserProfile { uid, displayName, String? email, bool isAnonymous }`; `static String guestName(String uid)` → `'Player-${uid.substring(0, 4).toUpperCase()}'`.
- `abstract interface class AuthRepository { Stream<UserProfile?> authStateChanges(); UserProfile? get currentUser; Future<Result<UserProfile>> signInAnonymously(); Future<Result<UserProfile>> signInWithEmail(String email, String password); Future<Result<UserProfile>> registerWithEmail(String email, String password, String displayName); Future<void> signOut(); }`
- `String authErrorMessage(String code)` — `invalid-email` "That email address doesn't look right.", `user-not-found`/`wrong-password`/`invalid-credential` "Wrong email or password.", `email-already-in-use` "An account with this email already exists.", `weak-password` "Password must be at least 6 characters.", `network-request-failed` "No internet connection. Check your connection and try again.", default "Sign-in failed. Please try again."
- `class ScoreEntry { id, uid, displayName, score, accuracy, bestStreak, categoryId, categoryName, difficulty, DateTime createdAt; Map<String, Object?> toMap(); factory ScoreEntry.fromMap(String id, Map<String, Object?> map); }` — `toMap` omits `id`; `createdAt` stored as `Timestamp` only inside the Firestore repo (map uses `DateTime`, repo converts).
- `abstract interface class ScoreboardRepository { Future<Result<void>> submit(ScoreEntry entry); Stream<Result<List<ScoreEntry>>> topScores({int? categoryId}); }` — top `scoreboardLimit`, score descending.
- `FirebaseAuthRepository(FirebaseAuth)` / `FirestoreScoreboardRepository(FirebaseFirestore)` — thin wrappers (catch `FirebaseException` → `Err(authErrorMessage(code))` / "Couldn't reach the scoreboard. Your score is saved on this phone."). Registration writes `users/{uid}` `{displayName, email, createdAt}`. Not unit-tested (needs a real backend); verified in Task 16.
- In-memory implementations behave like the real ones (used by tests and by the app until Firebase is configured).
- `firestore.rules`: `scores` readable by anyone signed in; create only if `request.auth.uid == request.resource.data.uid`, `score is int`, `0 <= score <= 400`; no update/delete. `users/{uid}` read/write only by that uid. `firestore.indexes.json`: `scores` (`categoryId` ASC, `score` DESC).

- [ ] **Step 1: Failing tests:** `guestName('abcd1234') == 'Player-ABCD'`; every `authErrorMessage` code above; `ScoreEntry` `toMap`/`fromMap` round-trip; in-memory auth: anonymous sign-in emits a guest profile, register then signIn works, wrong password → `Err('Wrong email or password.')`, duplicate email → already-exists text, signOut emits `null`; in-memory scoreboard: returns at most 20 sorted descending, category filter works, stream emits after `submit`.
- [ ] **Steps 2–4:** FAIL → implement → PASS, analyze clean (Firebase classes must compile).
- [ ] **Step 5:** Commit + push: `feat(auth,scoreboard): add repositories, models and Firestore rules`.

### Task 7: Providers + QuizController

**Files:** `lib/app/providers.dart` (shared infra providers), `lib/features/categories/presentation/categories_providers.dart`, `lib/features/quiz/presentation/{quiz_state,quiz_controller}.dart`, `lib/features/results/presentation/results_controller.dart`, `lib/features/auth/presentation/auth_providers.dart`, `lib/features/scoreboard/presentation/scoreboard_providers.dart`; tests mirror (`fakeAsync`).

**Interfaces (produces):**
- `app/providers.dart`: `sharedPreferencesProvider` (throws `UnimplementedError` unless overridden), `httpClientProvider`, `requestThrottleProvider`, `sessionTokenStoreProvider`, `triviaApiProvider`, `categoriesApiProvider`, `bestScoresStoreProvider`, `authRepositoryProvider`, `scoreboardRepositoryProvider` (last two default to in-memory until Task 16).
- `categoriesProvider` = `FutureProvider<List<Category>>` (throws `UserFacingException` on `Err`); `selectedDifficultyProvider` = `NotifierProvider<DifficultyNotifier, Difficulty>` with `void select(Difficulty)`.
- `quiz_state.dart`: `sealed class QuizState`; `QuizIdle`, `QuizLoading`, `QuizError(String message)`, `QuizInProgress(QuizRound round, int secondsLeft, AnswerFeedback? feedback)`, `QuizFinished(QuizRound round)`; `class AnswerFeedback { String? selected; String correctAnswer; bool isCorrect; int points; }`.
- `quizControllerProvider` = `NotifierProvider<QuizController, QuizState>`: `Future<void> start(Category category, Difficulty difficulty)`; `void answer(String choice)`; `void retry()` (re-runs last `start`); `void quit()` (cancel timers → `QuizIdle`). One `Timer.periodic(1 s)` decrements `secondsLeft`; at 0 → timeout. After answer/timeout: set `feedback`, stop the tick, `Timer(feedbackDuration)` → `advance()` or `QuizFinished`. `answer` ignored unless `QuizInProgress` with `feedback == null`. Timers cancelled in `ref.onDispose` and on `start`.
- `resultsControllerProvider` = `NotifierProvider<ResultsController, SaveStatus>`; `sealed class SaveStatus` = `SaveIdle | Saving | Saved(bool isNewBest, String? warning)`; `Future<void> save(QuizRound round)` saves local best and submits a `ScoreEntry` for `authRepository.currentUser` (`warning` = scoreboard error text; never throws). Saving the same round twice is a no-op.
- `authStateProvider` = `StreamProvider<UserProfile?>`; `authControllerProvider` = `AsyncNotifierProvider<AuthController, void>` with `signInAnonymously()`, `signInWithEmail(email, pw)`, `register(email, pw, name)`, `signOut()` (state `AsyncError(UserFacingException(msg))` on `Err`).
- `scoreboardFilterProvider` = `NotifierProvider<ScoreboardFilter, int?>` (`null` = all, `void set(int?)`); `topScoresProvider` = `StreamProvider<List<ScoreEntry>>` watching the filter.

- [ ] **Step 1: Failing tests (repositories faked via overrides; `MockClient` for TriviaApi):** start → `QuizLoading` → `QuizInProgress(secondsLeft 15)`; `elapse(3 s)` → 12; correct answer at 12 → feedback points 22, then after 1 s next question with 15; timeout after 15 s → feedback with `selected == null`, `isCorrect false`; second tap during feedback ignored (score unchanged, index advances once); answering all 10 → `QuizFinished`; API `Err` → `QuizError(message)`; dispose container mid-round then `elapse(30 s)` → no exceptions; `start` again after `quit` → fresh round score 0. ResultsController: new best → `Saved(isNewBest: true)`, scoreboard failure → `Saved(warning: …)`, second `save` no extra submit. Scoreboard filter changes the emitted list.
- [ ] **Steps 2–4:** FAIL → implement → PASS, analyze clean.
- [ ] **Step 5:** Commit + push: `feat(state): add Riverpod providers and quiz controller with timer`.

### Task 8: Theme, router, reusable widgets (2A part 1)

**Files:** `lib/app/{theme,router,app}.dart`, `lib/core/widgets/{answer_button,timer_ring,score_chip,error_retry_view,app_logo}.dart`; widget tests mirror. Delete `lib/core/widgets/README.md`.

**Interfaces (produces):**
- `theme.dart`: `ThemeData lightTheme()`, `ThemeData darkTheme()`, `extension QuizColors on ColorScheme { Color get correct; Color get wrong; Color get streak; }`.
- `router.dart`: `abstract final class Routes { login, home, categories, quiz, results, scoreboard }` (`'/'`, `'/home'`, …) and `Route<dynamic> onGenerateRoute(RouteSettings)`. `app.dart`: `QuizRushApp` = `MaterialApp` with both themes, `ThemeMode.system`, `home: AuthGate` (Login when signed out, Home when signed in, watching `authStateProvider`).
- `enum AnswerVisualState { idle, correct, wrong, dimmed }`; `AnswerButton({required String text, required int index, required int total, required AnswerVisualState state, VoidCallback? onTap})` — `AnimatedContainer` colour (300 ms), shake (`AnimationController` 400 ms, `sin` offset ±8 px) when it becomes `wrong`, skipped when `MediaQuery.disableAnimationsOf(context)`; `Semantics(button: true, label: 'Answer $index of $total: $text${state==correct?', correct':state==wrong?', wrong':''}')`.
- `TimerRing({required int secondsLeft, required int totalSeconds, required int questionIndex, required bool running})` — `AnimationController(duration: 15 s)` restarted when `questionIndex` changes, stopped when `running` false; `CustomPainter` arc; colour correct → streak (≤ 10 s) → wrong (≤ 5 s); centre text `secondsLeft`; `Semantics(label: '$secondsLeft seconds left')`.
- `ScoreChip({required int score, int streak = 0})` — wrapped in `Hero(tag: 'score-chip')`; shows 🔥 + streak when `streak >= streakThreshold`; label `'Score $score'`.
- `ErrorRetryView({required String message, required VoidCallback onRetry})`.
- `AppLogo({double size = 96})` — `Hero(tag: 'app-logo')`, icon + "QuizRush", label "QuizRush logo".

- [ ] **Step 1: Failing widget tests:** AnswerButton semantics label and colour for `correct`/`wrong` (reads `colorScheme.correct`), shake offset non-zero mid-animation and zero with `disableAnimations: true`; TimerRing shows "7" and label "7 seconds left"; ScoreChip shows streak only from 3; ErrorRetryView calls `onRetry`.
- [ ] **Steps 2–4:** FAIL → implement → PASS, analyze clean.
- [ ] **Step 5:** Commit + push: `feat(ui): add theme, router and reusable widgets`.

### Task 9: Login, Home, Categories screens (2A part 2)

**Files:** `lib/features/auth/presentation/login_screen.dart`, `lib/features/home/presentation/home_screen.dart` (new feature folder — Home owns no data), `lib/features/categories/presentation/categories_screen.dart`; widget tests mirror. Shared test helper `test/helpers/test_app.dart`: `Widget testApp(Widget child, {List overrides})` wrapping `ProviderScope(retry: null-fn)` + themes + `onGenerateRoute`.

- Login: `AppLogo`, "Play as guest" button, email + password fields (+ display name in register mode), "Sign in"/"Create account" toggle, inline error from `authControllerProvider`, loading indicator. Validation (empty email / password < 6) via `String? validateEmail(String?)`, `String? validatePassword(String?)` in `lib/features/auth/domain/validators.dart` (unit-tested).
- Home: `AppLogo`, "Hi, {displayName}", overall best score (`bestScoresStoreProvider`), "Play" → categories, "Scoreboard", sign-out icon (label "Sign out").
- Categories: `SegmentedButton<Difficulty>` bound to `selectedDifficultyProvider`, list of categories (`categoriesProvider`) with loading spinner / `ErrorRetryView` (retry = `ref.invalidate(categoriesProvider)`), tap → `quizController.start(...)` + `pushNamed(Routes.quiz)`.

- [ ] **Step 1: Failing tests:** validators; Login guest tap calls repository and AuthGate shows Home with "Hi, Player-…"; wrong password shows the message; Home sign-out returns to Login; Categories shows names from overridden `categoriesProvider`, error state shows retry, selecting "Hard" updates provider, tapping a category navigates to quiz route.
- [ ] **Steps 2–4:** FAIL → implement → PASS, analyze clean.
- [ ] **Step 5:** Commit + push: `feat(ui): add login, home and categories screens`.

### Task 10: Quiz + Results screens with animations

**Files:** `lib/features/quiz/presentation/quiz_screen.dart`, `lib/features/quiz/presentation/widgets/question_card.dart`, `lib/features/results/presentation/results_screen.dart`, `lib/features/results/presentation/widgets/confetti.dart`; widget tests mirror.

- Quiz: top row `ScoreChip` + question "3 / 10" + `TimerRing`; animated progress bar (`TweenAnimationBuilder<double>` 400 ms); `AnimatedSwitcher` (slide-left + fade, 350 ms) keyed by `currentIndex` around `QuestionCard` + answers; answer states from `feedback`; `QuizLoading` spinner "Getting questions…", `QuizError` → `ErrorRetryView` (`retry()`); `ref.listen` → on `QuizFinished` call `resultsController.save(round)` then `pushReplacementNamed(Routes.results)`; `PopScope` back → confirm dialog "Quit this round?" → `quit()`. Feedback announced with `Semantics(liveRegion: true)` "Correct! +N" / "Wrong. The answer was X".
- Results: `ScoreChip` Hero target, count-up score (`TweenAnimationBuilder<int>` 1200 ms), accuracy %, best streak, "New best!" badge when `Saved.isNewBest`, scoreboard warning text, `Confetti` (`AnimationController` 2 s, ~60 particles `CustomPainter`, seeded `Random`) when new best or accuracy ≥ 0.7 and animations enabled; buttons "Play again" (same category/difficulty → `start` + `pushReplacementNamed(Routes.quiz)`), "Scoreboard", "Home" (`popUntil` home).

- [ ] **Step 1: Failing tests (controller fed by `MockClient` with fixed 10 questions):** quiz shows question 1 text and "1 / 10"; tap correct → button labelled "…, correct" and score chip "Score 25"; `pump(1 s)` → question 2; tapping during reveal ignored; after 15 s pump timeout reveals answer; finishing 10 → Results shows final score, accuracy "100%", "New best!"; Play again → back on Quiz with "Score 0"; back button shows quit dialog.
- [ ] **Steps 2–4:** FAIL → implement → PASS, analyze clean.
- [ ] **Step 5:** Commit + push: `feat(ui): add quiz and results screens with animations`.

### Task 11: Scoreboard screen

**Files:** `lib/features/scoreboard/presentation/scoreboard_screen.dart`; test mirror.

- Dropdown "All categories" + `categoriesProvider` names → `scoreboardFilterProvider`; list rank / name / category·difficulty / score; current user's rows highlighted + "(you)"; medals 🥇🥈🥉 for top 3 with semantic "Rank 1"; empty state "No scores yet — be the first!"; error → message. Rows fade/slide in (staggered `TweenAnimationBuilder`, skipped with reduced motion).
- [ ] **Step 1: Failing tests:** shows entries in descending order; filter shows only that category; current user marked "(you)"; empty state text.
- [ ] **Steps 2–4:** FAIL → implement → PASS, analyze clean.
- [ ] **Step 5:** Commit + push: `feat(scoreboard): add leaderboard screen with category filter`.

### Task 12: App wiring + end-to-end smoke

**Files:** `lib/main.dart`, `test/widget_test.dart` → replace with `test/app_flow_test.dart`.

- `main`: `WidgetsFlutterBinding.ensureInitialized()`, `SharedPreferences.getInstance()`, `runApp(ProviderScope(retry: (_, __) => null, overrides: [sharedPreferencesProvider.overrideWithValue(prefs)], child: QuizRushApp()))`.
- [ ] **Step 1: Failing test:** full flow with `MockClient` + in-memory repos: guest login → Play → pick category → answer 10 → Results → Scoreboard shows the new score with "(you)".
- [ ] **Steps 2–4:** FAIL → implement → PASS; also `flutter run -d chrome` launches without exceptions (check console output).
- [ ] **Step 5:** Commit + push: `feat(app): wire providers and add end-to-end flow test`.

### Task 13: Stage 3B — accessibility, icon, splash, release APK

**Files:** `android/app/src/main/AndroidManifest.xml` (INTERNET permission, `android:label="QuizRush"`), `tool/generate_icon.ps1` (System.Drawing: 1024×1024 PNG, `#5B3DF5` rounded square, white bolt/question glyph, plus transparent-background foreground for adaptive icon) → `assets/icon/{icon,foreground}.png`; `pubspec.yaml` `flutter_launcher_icons` + `flutter_native_splash` (dev deps + config: background `#5B3DF5`, adaptive background `#5B3DF5`, splash image `assets/icon/foreground.png`, android_12 section); `test/accessibility_test.dart`; `test/android_manifest_test.dart`.

- [ ] **Step 1: Failing tests:** manifest file contains `android.permission.INTERNET` and `android:label="QuizRush"`; for Login, Home, Categories, Quiz, Results, Scoreboard: `expectLater(tester, meetsGuideline(androidTapTargetGuideline / labeledTapTargetGuideline / textContrastGuideline))` in light **and** dark theme.
- [ ] **Step 2:** Run → FAIL; fix labels/contrast/tap sizes until PASS.
- [ ] **Step 3:** `powershell -File tool/generate_icon.ps1`, `dart run flutter_launcher_icons`, `dart run flutter_native_splash:create`.
- [ ] **Step 4:** `flutter build apk --release` → `build\app\outputs\flutter-apk\app-release.apk` exists (record size). Note in README: signed with debug keys (fine for coursework, not Play Store).
- [ ] **Step 5:** analyze + test clean; commit + push: `feat(release): accessibility pass, app icon, splash and release build`.

### Task 14: Stage 3A — test report + bug list

**Files:** `docs/test_report.md`, `docs/bug_list.md`.

- [ ] **Step 1:** `flutter test --coverage --reporter expanded`; compute line coverage from `coverage/lcov.info` (sum `LH`/`LF`, overall and per feature, via a short PowerShell one-liner recorded in the report).
- [ ] **Step 2:** `docs/test_report.md`: environment, how to run, table of test files → what they prove → count, real totals and coverage from Step 1, manual test checklist (device run, offline mode, rate-limit message, dark mode, TalkBack), known gaps (Firebase repos tested manually in Task 16).
- [ ] **Step 3:** `docs/bug_list.md`: every real defect found during Tasks 2–13 (from review findings and `git log`), each with ID, severity, steps, cause, fix commit, status; plus open known limitations. Do not invent bugs.
- [ ] **Step 4:** Commit + push: `docs: add test report and bug list (stage 3A)`.

### Task 15: Stage 3C + viva docs

**Files:** `README.md`, `docs/architecture.md`, `docs/user_guide.md`, `docs/demo_script.md`, `docs/presentation_outline.md`, `docs/viva_guide.md`.

- README: features, screenshots placeholder list, setup (Flutter, `flutter pub get`, Firebase steps), run/test/build commands, folder structure, links to every doc, stage checklist all ticked.
- `architecture.md`: Mermaid layer diagram (presentation → providers → repositories → OpenTDB/Firebase/SharedPreferences), provider dependency graph, sequence diagram of one answered question (tap → controller → scoring → feedback 1 s → next).
- `user_guide.md`: plain-language how to play, scoring with a worked example, scoreboard, troubleshooting messages (each user-facing error text and what to do).
- `demo_script.md`: timed 2:00 script (0:00–0:15 intro … ) with what to show and say.
- `presentation_outline.md`: ~10 slides with bullet content + speaker notes.
- `viva_guide.md`: simple explanation of each part (what it does, how, why chosen, file to open), then 20 likely examiner questions with model answers (Riverpod vs setState, why retry disabled, rate limit handling, token codes, shuffle-once, timer design, testing timers with fakeAsync, Firestore rules, anonymous auth, Hero, AnimatedSwitcher, accessibility, release signing, etc.).
- [ ] **Step 1:** Write all files; every file path/command mentioned must exist (check with Glob).
- [ ] **Step 2:** Commit + push: `docs: add README, architecture, user guide, demo, presentation and viva guide`.

### ⏸ STOP — owner action needed (Firebase login)

Tell the owner exactly: install Firebase CLI (`npm install -g firebase-tools`) if missing, `firebase login`, create a project in the Firebase console (enable Anonymous + Email/Password sign-in, create Firestore in production mode), `dart pub global activate flutterfire_cli`, `flutterfire configure --project=<id> --platforms=android,web`. Then continue with Task 16.

### Task 16: Firebase hookup (after owner action)

**Files:** generated `lib/firebase_options.dart` + Android Gradle changes; `lib/main.dart`; `lib/app/providers.dart` (default `authRepositoryProvider`/`scoreboardRepositoryProvider` → Firebase implementations); `firebase.json` rules/indexes entries.

- [ ] **Step 1:** `main`: `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` before `runApp`; switch provider defaults. Tests keep overriding with in-memory repos.
- [ ] **Step 2:** `firebase deploy --only firestore:rules,firestore:indexes`.
- [ ] **Step 3:** Manual check on emulator/Chrome: guest login, email register + sign-in, finish a round, score appears on scoreboard, filter works; record results in `docs/test_report.md`.
- [ ] **Step 4:** `flutter build apk --release` again; analyze + test clean; update README/bug list.
- [ ] **Step 5:** Commit + push: `feat(firebase): connect Firebase Auth and Firestore scoreboard`.
