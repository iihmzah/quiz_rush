# QuizRush viva guide

How to use this page: Part A explains every area of the project in plain words (what it does, how it works, why I chose it, which file to open).
Part B has 20 questions an examiner is likely to ask, with short answers you can say out loud.
Every file named here exists; open it on screen while you talk.

Honest status to say first if asked: the app is complete and tested and is connected to Firebase (project `quiz-rush-290fc`). All 19 manual checks passed on a real phone (Samsung Galaxy A24, SM-A245F, Android 16, on 2026-12-07), but the Firebase classes have no automated tests (LIM-14).

---

## Part A. The parts of the project

### 1. Project structure

- **What:** code is grouped by feature (`categories`, `quiz`, `results`, `scoreboard`, `auth`, `home`), not by type.
  Each feature has `data/` (talks to the internet or Firebase), `domain/` (plain models and rules) and `presentation/` (screens and providers).
  Shared things are in `lib/app/` (theme, router, constants, providers) and `lib/core/` (errors, network helpers, shared widgets).
- **How:** `lib/main.dart` loads local storage, then starts the app inside a `ProviderScope`. `lib/app/app.dart` builds the `MaterialApp`
  with named routes from `lib/app/router.dart`.
- **Why:** everything about one feature is in one place, so it is easy to find and test. Tests in `test/` mirror `lib/`.
- **Open:** `lib/main.dart`, `lib/app/router.dart`, `docs/architecture.md`.

### 2. Models

- **What:** small immutable classes: `Category`, `Difficulty` (enum), `Question`, `QuizRound`, `UserProfile`, `ScoreEntry`.
- **How:** "immutable" means an object never changes; `QuizRound.recordAnswer` and `advance()` return a **new** round. `Question` keeps its lists
  unmodifiable. `ScoreEntry` has `toMap` and `fromMap` to convert to and from Firestore data.
- **Why:** unchanging objects cannot be broken by accident, and make state changes easy to follow and test.
- **Open:** `lib/features/quiz/domain/quiz_round.dart`, `lib/features/quiz/domain/question.dart`, `docs/data_model.md`.

### 3. Scoring

- **What:** a correct answer gives `10 + secondsLeft`. From the 3rd correct answer in a row it is multiplied by 1.5 and rounded down. Wrong or timeout gives 0.
- **How:** one pure function `pointsFor(correct, secondsLeft, newStreak)` in `scoring.dart`; `QuizRound.recordAnswer` calls it and updates score and streak.
  Constants (`streakThreshold = 3`, `streakMultiplier = 1.5`) are in `lib/app/constants.dart`.
- **Example:** three instant correct answers = 25 + 25 + 37 = 87. A full perfect instant round = 25 + 25 + 8 x 37 = 346.
- **Why:** a pure function (same input, same output, no timers) is the easiest thing to unit test.
- **Open:** `lib/features/quiz/domain/scoring.dart`, `test/features/quiz/domain/scoring_test.dart`.

### 4. Open Trivia DB client: rate limit and token

- **What:** `TriviaApi` downloads 10 questions; `CategoriesApi` downloads the category list.
- **How (rate limit):** the server allows 1 request per 5 seconds. `RequestThrottle.run` puts every request in a queue and starts each one at least
  5 seconds after the previous request finished (counting from the end, so a slow network can never squeeze two requests closer than 5 s). One throttle (`requestThrottleProvider`) is shared by both APIs.
- **How (token):** the app asks for a session token once and stores it (`SessionTokenStore`, in `shared_preferences`). The server then does not send
  questions it already sent for that token.
- **How (response codes):** 0 = questions OK. 1 = not enough questions, message shown. 2 = invalid parameter, generic message. 3 = token not found, the
  token is cleared and a new one requested. 4 = token has no more questions, the token is reset. Codes 3 and 4 recover **once** (`canRecover`), so there is
  never a loop. 5 = rate limit, "quiz server is busy" message (also when the token request or token reset gets code 5).
- **How (text):** the request has `encode=url3986`, so text is percent-encoded and decoded with `decodeTriviaText` (no strange `&quot;` in questions).
- **How (answers):** the four answers are shuffled once, in `questionFromJson`, and stored in `Question.answers`. Rebuilding the screen never reshuffles.
- **How (errors):** `getJson` has a 10-second timeout; `messageForError` turns exceptions into messages. The API returns a typed `Result` (`Ok` or `Err(message)`).
- **Why:** the project rules say to respect the rate limit, and failing politely with Retry is better than crashing.
- **Open:** `lib/features/quiz/data/trivia_api.dart`, `lib/core/network/request_throttle.dart`, `lib/core/network/api_support.dart`,
  `lib/features/quiz/data/question_dto.dart`, `test/features/quiz/data/trivia_api_test.dart`.

### 5. Riverpod state management

- **What:** Riverpod providers hold the app's shared objects and state. No code generation.
- **How:** `lib/app/providers.dart` creates shared objects (HTTP client, throttle, token store, APIs, best scores store, auth and scoreboard repositories).
  Controllers are `Notifier` classes: `QuizController`, `ResultsController`, `AuthController`. Screens use `ref.watch` to show state and `ref.read` to call methods.
  Failed loads (categories, scoreboard) become `AsyncError` with a `UserFacingException` so the screen can show the text.
- **Why:** many screens share one round and one user; Riverpod avoids passing data through constructors, and tests can swap any provider with
  `overrideWithValue`. No business logic sits in widgets (project rule).
- **Retry:** Riverpod 3 re-runs failed providers automatically. I turned that off in `main.dart` (`retry: (_, _) => null`) because it could fire requests faster than 1 per 5 seconds.
- **Open:** `lib/app/providers.dart`, `lib/main.dart`, `lib/features/auth/presentation/auth_providers.dart`.

### 6. Quiz controller and timer

- **What:** `QuizController` runs a round. Its state is a `sealed` class `QuizState`: `QuizIdle`, `QuizLoading`, `QuizError`, `QuizInProgress` (has optional `feedback`), `QuizFinished`.
- **How (timer):** one `Timer.periodic(1 s)` lowers `secondsLeft`. At 0 it records a wrong answer with `selected: null`. A tap calls `answer(choice)`.
  Both end in `_resolve`, which cancels the countdown, scores the answer and sets `feedback`. Then a 1-second `Timer` (`feedbackDuration`) calls `_next`.
- **How (safety):** taps are ignored while `feedback != null`, so a double tap cannot score twice. `start` ignores a second call while loading. A counter `_startId` drops a download that finishes after the
  player quit. `ref.onDispose` cancels the timers.
- **Why:** the controller's timer is the single source of truth. The ring animation is cosmetic, so a slow frame cannot change a score.
- **Open:** `lib/features/quiz/presentation/quiz_controller.dart`, `lib/features/quiz/presentation/quiz_state.dart`, `test/features/quiz/presentation/quiz_controller_test.dart`.

### 7. Animations (one by one)

| Animation | What it does | How | Why | File |
|---|---|---|---|---|
| Timer ring | Arc shrinks over 15 s; green, amber at 10 s, red at 5 s | `CustomPainter` + `AnimationController` (stopped during the 1 s reveal) | Smooth shrinking needs per-frame drawing; the number inside comes from the controller | `lib/core/widgets/timer_ring.dart` |
| Answer colour | Button fades to green or red (300 ms), others dim | `AnimatedContainer` + `AnimatedOpacity` | Implicit animation: just change the colour | `lib/core/widgets/answer_button.dart` |
| Shake | A wrong button wiggles left-right for 400 ms | `AnimationController` + sine wave in `Transform.translate` | Gives physical feedback; only when it turns wrong | `lib/core/widgets/answer_button.dart` |
| Progress bar | Bar grows smoothly per answered question | `TweenAnimationBuilder` | Easiest way to animate to a new number | `lib/features/quiz/presentation/quiz_screen.dart` |
| Question slide | Old card leaves left, new one arrives from the right | `AnimatedSwitcher` with a new `ValueKey` per question | It animates when the key changes; feedback changes keep the key so buttons just recolour | `lib/features/quiz/presentation/quiz_screen.dart` |
| Hero | Two flights: the score chip flies from Quiz to Results, and the logo flies from Home to Categories (and back). Login shares the logo tag but does not fly, because `AuthGate` swaps Login and Home inside one route. | `Hero` with the same tag on both screens (`score-chip`, `app-logo`); `FittedBox` inside the logo lets it scale smoothly in flight | Shows continuity between screens | `lib/core/widgets/score_chip.dart`, `lib/core/widgets/app_logo.dart` |
| Score count-up | Number counts from 0 to the score in 1.2 s | `TweenAnimationBuilder<int>` | Rewarding, and cheap to build | `lib/features/results/presentation/results_screen.dart` |
| Confetti | 60 falling pieces for 2 s, played once | `CustomPainter` repainting from an `AnimationController`; shown on a new best **or** accuracy of 70 % or more | Decorative, ignores taps, hidden from screen readers | `lib/features/results/presentation/widgets/confetti.dart` |
| Scoreboard rows | Rows fade and slide up one after another | `TweenAnimationBuilder`, duration grows with rank | Staggered entrance looks lively | `lib/features/scoreboard/presentation/scoreboard_screen.dart` |
| Reduced motion | No shake, slide, count-up or confetti; colours and the 1 s reveal stay | `MediaQuery.disableAnimationsOf(context)` | Respects the phone's accessibility setting | used in all files above |

Rule of thumb I used: **implicit** animation (`AnimatedContainer`, `TweenAnimationBuilder`) when I only need "go to the new value";
`AnimationController` when I need to start, stop or repeat by hand (ring, shake, confetti).

### 8. Firebase auth, Firestore and rules

- **Status:** connected. `main.dart` calls `Firebase.initializeApp`, and `authRepositoryProvider` / `scoreboardRepositoryProvider` return the Firebase classes. Tests override both with the in-memory fakes so they need no network.
- **Auth:** `FirebaseAuthRepository` supports anonymous sign-in ("Play as guest") and email + password. `AuthGate` shows Login or Home depending on `authStateProvider`.
  Guests are named `Player-` + first 4 characters of the uid. Registration creates the account first; if saving the display name or profile fails afterwards, it still reports success (bug BUG-01, fixed).
  Firebase error codes are turned into friendly text by `authErrorMessage`.
- **Firestore:** `FirestoreScoreboardRepository` adds documents to the `scores` collection and streams the top 20 ordered by `score`, optionally filtered by `categoryId`.
  That filtered query needs the index in `firestore.indexes.json` (`categoryId` ascending, `score` descending).
- **Rules (`firestore.rules`):** `scores`: signed-in users can read; create only if `uid` equals your own uid and `score` is an int from 0 to 400; update and delete never.
  `users/{uid}`: only that user can read or write.
- **Why:** an interface (`AuthRepository`, `ScoreboardRepository`) lets the app and tests run without Firebase, and the real classes drop in later.
- **Open:** `lib/features/auth/data/firebase_auth_repository.dart`, `lib/features/scoreboard/data/firestore_scoreboard_repository.dart`, `firestore.rules`, `docs/data_model.md`.

### 9. Local storage

- **What:** `shared_preferences` stores the best score per category and difficulty (keys like `best_9_medium`), the overall best (`best_overall`) and the Open Trivia DB token (`opentdb_token`).
- **How:** `BestScoresStore.saveIfBest` returns true only if the score is strictly higher; `ResultsController.save` uses that for the "New best!" badge. `main()` loads `SharedPreferences`
  once and `sharedPreferencesProvider` hands it out.
- **Why:** it is simple, works offline, and is enough for a few numbers. Home reads `overallBestProvider`.
- **Open:** `lib/features/results/data/best_scores_local.dart`, `lib/features/results/presentation/results_controller.dart`.

### 10. Accessibility

- **What:** answer buttons read "Answer 2 of 4: text, correct"; the ring reads "N seconds left"; the feedback line is a live region (announced by itself); medals read "Rank N".
- **Not colour alone:** results also use icons and words. Text on green, red and amber is dark (`onStatusColor`) because white fails contrast.
- **Tests:** `test/accessibility_test.dart` checks text contrast, 48 px tap targets and labelled tap targets on the main screens in light and dark mode.
- **Reduced motion:** see animations above.
- **Open:** `lib/app/theme.dart`, `lib/core/widgets/answer_button.dart`, `test/accessibility_test.dart`.

### 11. Testing

- **What:** 194 tests, all passing, 98.6 % line coverage (1065 of 1080 lines) of the files the tests load; `flutter analyze` is clean.
- **How:** unit tests for models, scoring and API; controller tests; widget tests for each screen; one end-to-end test (`test/app_flow_test.dart`) plays a full round.
  Fakes replace the network (`MockClient`), auth, scoreboard and `SharedPreferences`. Time-based code is tested with `fakeAsync` (from the `fake_async` package) or `tester.pump(Duration)`,
  so 15 seconds pass instantly.
- **Honest gaps:** `FirebaseAuthRepository`, `FirestoreScoreboardRepository` and `main.dart` are never loaded by a test, so their real coverage is 0 %. Firestore rules are deployed (2026-12-07) and compiled without errors, but no automated rules test exists yet; check them by hand in the Firebase console Rules Playground.
- **Open:** `docs/test_report.md`, `test/features/quiz/presentation/quiz_controller_test.dart`, `test/features/quiz/data/trivia_api_test.dart`.

### 12. Release build

- **What:** `flutter build apk --release` creates `build/app/outputs/flutter-apk/app-release.apk` (about 51 MB).
- **Signing:** it is signed with Flutter's **debug key** (`signingConfig = signingConfigs.getByName("debug")` in `android/app/build.gradle.kts`). That installs on a phone, but Google Play needs your own release key.
- **Bugs found in release work:** the INTERNET permission was only in the debug/profile manifests, so a release app could not reach the internet (BUG-06, fixed in the main manifest;
  `test/android_manifest_test.dart` guards it). The Gradle memory setting was too big for the machine (BUG-07).
- **Also:** custom app icon and splash screen (`assets/icon/`, generated by `tool/generate_icon.ps1`), app name "QuizRush".
- **Open:** `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`, `docs/bug_list.md`.

---

## Part B. 20 likely examiner questions

**1. Why Riverpod and not just `setState`?**
`setState` only updates one widget. A round is used by the Categories, Quiz and Results screens, and the user by Login, Home and Scoreboard. Riverpod keeps that state in one place outside the widgets, lets me
test it without a screen, and lets tests swap any dependency. I still use `setState` for small local things such as the show-password eye on Login.

**2. Why did you turn off Riverpod's retry?**
Riverpod 3 automatically retries a provider that failed. Open Trivia DB allows only 1 request per 5 seconds, so hidden retries could break that limit. I set `retry: (_, _) => null` in `main.dart` (and in the test helper), so a failure shows
the message and the user decides to tap Retry.

**3. How do you handle the rate limit?**
`RequestThrottle` queues every request and starts each one at least 5 seconds after the previous request finished. One throttle is shared by the questions, token and categories calls. While waiting, the quiz screen explains that loading can take up to 15 seconds. If the server still answers code 5 (also on a token call), the app shows "The quiz server is busy" and
a Retry button. Nothing calls the API in a loop.

**4. What are the response codes and how do you handle 3 and 4?**
0 ok, 1 no results, 2 invalid parameter, 3 token not found, 4 token empty (all questions used), 5 rate limit. For 3 I clear the stored token and ask for a new one; for 4 I reset the token. Each recovers **once** (`canRecover`), then tries again;
if it fails a second time the user sees a generic message. That stops infinite loops.

**5. Why shuffle the answers once, in the DTO?**
If the shuffle were in `build`, every rebuild (for example when the timer ticks every second) would move the buttons while the player is reading. The DTO (`questionFromJson`) shuffles once and `Question.answers` keeps that order for good.

**6. Why does the controller own the timer and not the animation?**
The score depends on `secondsLeft`. A `Timer.periodic` counts whole seconds reliably. An `AnimationController` follows frames, which can be late. So the controller's timer is the truth and the ring is only a drawing. It also makes testing easy.

**7. How did you test timers without waiting 15 seconds?**
With a fake clock. `fakeAsync` (package `fake_async`) lets the test say "15 seconds passed" and run the timers at once. In widget tests, `tester.pump(const Duration(seconds: 1))` does the same. The throttle uses
`Future.delayed` instead of `DateTime.now` exactly so the fake clock can control it.

**8. Explain your Firestore rules.**
Signed-in users can read `scores`. They can create a score only if the document's `uid` is their own uid and `score` is an integer between 0 and 400 (the highest possible round is 346, so 400 leaves headroom). Nobody can update or delete a score.
`users/{uid}` can only be read or written by that user. A limitation: other fields such as `displayName` are not validated yet.

**9. Why anonymous authentication?**
So a player can start in one tap without making an account, but still gets a real `uid` that the rules can check. Later they can use email sign-in. Guests get a generated name like `Player-A1B2`.

**10. Is Firebase working right now?**
It is connected: `Firebase.initializeApp` runs in `main.dart` with the generated `firebase_options.dart`, and the providers in `lib/app/providers.dart` return `FirebaseAuthRepository` and `FirestoreScoreboardRepository`. Because the screens only know the abstract repository interfaces, switching was a small change. The automated tests still use the in-memory fakes (they override the two providers), so they run without internet and are fast. The honest gap: the Firebase classes themselves have no automated tests (LIM-14), but I checked them by hand: all 19 manual checks passed on a Samsung Galaxy A24 (SM-A245F, Android 16) on 2026-12-07.

**11. How does the Hero animation work?**
A `Hero` widget on two screens with the **same tag** makes Flutter fly the widget between them during navigation. There are two flights: the score chip, tag `score-chip` (Quiz to Results), and the logo, tag `app-logo` (Home to Categories, where the big logo shrinks into a small one). Login also shows the logo, but Login to Home does not fly because `AuthGate` swaps the screens inside one route, not with navigation. The tag must be unique on each screen.

**12. Why `AnimatedSwitcher` for the question slide?**
It animates automatically when its child changes. I give each `QuestionCard` a `ValueKey` of the question index, so a new question is seen as a new child and slides in from the right while the old one leaves. During feedback the key stays the same,
so the buttons recolour instead of sliding.

**13. What did you do for accessibility?**
Screen-reader labels (for example "Answer 2 of 4: Paris, correct"), a live-region feedback line, ring that reads the seconds left, icons and words in addition to colour, dark text on coloured buttons for contrast, 48 px tap targets, and a reduced-motion
mode. `test/accessibility_test.dart` checks contrast, tap size and labels in light and dark mode.

**14. Why is the release APK signed with a debug key?**
It is a coursework app that I install directly, and the debug key makes `flutter build apk --release` work with no extra set-up. The Play Store does not accept it; for that I would create my own keystore and configure it in `build.gradle.kts`.

**15. What was your hardest bug?**
The release APK could not use the internet: INTERNET permission was only in the debug and profile manifests that Flutter generates, so everything worked in `flutter run` but would fail in the release build. I found it while checking the release manifest,
moved the permission into the main manifest and added `test/android_manifest_test.dart` so it cannot come back.

**16. How do you avoid saving the same round twice or leaving a spinner forever?**
`ResultsController.save` remembers the round it saved and ignores the same round again. After any failure it forgets, so a retry can run. Every error becomes a warning on the Results screen instead of an exception. (This came from review findings BUG-02 and BUG-03.)

**17. What happens offline?**
Categories or questions fail with "No internet connection..." and a Retry button. Best scores live on the phone, so Home still shows them. If the scoreboard cannot be reached, Results shows "Couldn't reach the scoreboard. Your score is saved on this phone."
Firestore writes wait forever offline, so I stop waiting after 10 seconds.

**18. Why `Result` (Ok / Err) instead of exceptions?**
The project rule says every repository returns typed results with user-facing messages. A `sealed` `Result` forces the caller to handle both cases, and the message is already safe to show. The controllers still catch unexpected exceptions so nothing hangs.

**19. How good is your test coverage and what is missing?**
194 tests pass, line coverage is 98.6 % of the 45 files the tests load. Missing: the two Firebase classes and `main.dart` have no automated tests (real coverage 0 % there), and the Firestore rules are deployed (2026-12-07) and compiled without errors, but no automated rules test exists yet; check them by hand in the Firebase console Rules Playground. Nothing is tested against the real Open Trivia DB because it is
rate limited and its content changes.

**20. What would you improve?**
From my own `docs/bug_list.md` open limitations: (a) catch more exception types in the Firebase classes (LIM-01); (b) validate more fields in the Firestore rules, such as `displayName` length (LIM-03); (c) avoid a duplicate scoreboard entry when a save is retried (LIM-04);
(d) read the streak rule from one place instead of repeating "x1.5" in `question_card.dart` (LIM-06); (e) test the Firebase classes with the Firebase emulator (LIM-14); (f) sign the APK with a real key. 

---

## Quick facts to memorise

| Fact | Value |
|---|---|
| Questions per round / seconds per question | 10 / 15 |
| Points | 10 + seconds left; x1.5 (rounded down) from the 3rd correct in a row |
| Example | 25 + 25 + 37 = 87; perfect instant round = 346 |
| API limit | 1 request per 5 seconds (`apiMinInterval`) |
| Feedback time | 1 second (`feedbackDuration`) |
| Scoreboard | top 20 (`scoreboardLimit`), submit timeout 10 s |
| Tests / coverage | 194 / 98.6 % |
| APK | about 51 MB, debug key |
