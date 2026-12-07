# QuizRush test report (Stage 3A)

This report lists what is tested, the real numbers from the last run, and the
manual checks that still have to be done on a device. Bugs found while building
the app are in [bug_list.md](bug_list.md). The design the tests follow is in
[design.md](design.md).

## 1. Environment

| Item | Value |
|---|---|
| Flutter / Dart | Flutter 3.50.2, Dart 3.14 |
| OS used for the run | Windows 11 |
| Test framework | `flutter_test` (unit and widget tests), no device needed |
| State management under test | Riverpod 3.5 (providers overridden with fakes in tests) |
| Commit tested | `5b0552f` (`main`) |
| Date of run | 2026-12-06 |

## 2. How to run the tests

```bash
flutter test                      # run everything
flutter test --coverage           # also writes coverage/lcov.info (git-ignored)
flutter test test/features/quiz   # run one folder
flutter analyze                   # must print "No issues found!"
```

If Flutter is not on your PATH (Windows PowerShell):
`$env:Path = "C:\Users\hahar\flutter\bin;$env:Path"; flutter test`

The tests never call the real Open Trivia DB or Firebase. They use fake HTTP
clients, an in-memory auth repository, an in-memory scoreboard repository and a
fake `SharedPreferences`. The 5-second request throttle is replaced by a zero
delay in widget tests so they do not wait.
The app itself now uses the Firebase classes; every test overrides `authRepositoryProvider` and `scoreboardRepositoryProvider` with the in-memory fakes.

## 3. Results of the last run

Command: `flutter test --coverage --reporter expanded`

| Measure | Value |
|---|---|
| Tests run | **194** |
| Passed | **194** |
| Failed / skipped | 0 / 0 |
| `flutter analyze` | No issues found |
| Run time | about 1 min 40 s |

## 4. Test files

Counts are the number of tests the runner executed in each file (some files
generate tests in a loop, for example once for light and once for dark mode, so
a count can be higher than the number of `test(` lines in the source).
The counts add up to 194.

| File (under `test/`) | What it proves | Tests |
|---|---|---:|
| `core/errors/result_test.dart` | `Ok`/`Err` result type pattern-matches; `UserFacingException` keeps its message | 3 |
| `core/network/request_throttle_test.dart` | Second API request waits the 5 s minimum, counted from when the previous one finished; a failed request does not block the next one | 3 |
| `core/utils/html_decode_test.dart` | URL-encoded trivia text is decoded correctly | 1 |
| `core/widgets/widgets_test.dart` | Route names and colours; `AnswerButton` states, colours, icons, semantics, tap rules and shake; `TimerRing` seconds, restart, dispose, colour thresholds; `ScoreChip` streak display; error/retry view; logo | 15 |
| `features/auth/data/auth_error_messages_test.dart` | Every known Firebase error code maps to a friendly message | 1 |
| `features/auth/data/in_memory_auth_repository_test.dart` | Guest sign-in, register + sign in, wrong password / unknown email give the same message, duplicate email, weak password, sign out | 7 |
| `features/auth/domain/user_profile_test.dart` | Guest name = first 4 characters of the uid, upper-case | 1 |
| `features/auth/domain/validators_test.dart` | Email, password and display-name validation (empty, bad shape, too short, valid) | 8 |
| `features/auth/presentation/auth_providers_test.dart` | Auth controller: wrong password becomes an error, register then sign out, an action that throws never stays in loading | 4 |
| `features/auth/presentation/login_screen_test.dart` | Guest button reaches Home, wrong-password message, form validation, register mode | 4 |
| `features/categories/data/categories_api_test.dart` | Categories sorted by name and cached; offline / timeout / bad response map to messages | 4 |
| `features/categories/domain/category_test.dart` | Category equality and hashCode | 1 |
| `features/categories/presentation/categories_providers_test.dart` | Category list provider, error mapping, difficulty default is Medium | 3 |
| `features/categories/presentation/categories_screen_test.dart` | Category list, error + Retry, difficulty selection, tapping a category starts a round and opens the quiz | 4 |
| `features/home/presentation/home_screen_test.dart` | Greeting, best score "--" and saved best, sign out, Play and Scoreboard buttons, logo Hero flight to Categories | 6 |
| `features/quiz/data/question_dto_test.dart` | Question decoding keeps all four answers; seeded shuffle is deterministic | 3 |
| `features/quiz/data/session_token_store_test.dart` | Session token save / read / clear | 1 |
| `features/quiz/data/trivia_api_test.dart` | Open Trivia DB client: token request and reuse, `response_code` 1, 2, 3, 4, 5 handling with a single recovery and no loop, code 5 on token request/reset, offline, bad JSON, 5 s throttle (also between token and questions requests) | 14 |
| `features/quiz/domain/difficulty_test.dart` | Difficulty value and label | 1 |
| `features/quiz/domain/question_test.dart` | `isCorrect`, unmodifiable lists, equality | 3 |
| `features/quiz/domain/quiz_round_test.dart` | Round counters, streak reset, advance, last question | 7 |
| `features/quiz/domain/scoring_test.dart` | 10 + seconds left, streak x1.5 from 3 in a row, wrong = 0 | 3 |
| `features/quiz/presentation/quiz_controller_test.dart` | 15 s countdown, timeout is a wrong answer, taps ignored during feedback, 10 questions finish a round, errors, retry, quit, timers cancelled on dispose | 15 |
| `features/quiz/presentation/quiz_screen_test.dart` | Quiz screen flow: question text, correct and wrong feedback, 1 s reveal then next question, timeout, Results screen, play again, save once, quit dialog, loading view (with the wait explanation) and error view | 14 |
| `features/quiz/presentation/widgets/question_card_test.dart` | Which answer is idle / correct / wrong / dimmed; feedback text; card taps | 9 |
| `features/results/data/best_scores_local_test.dart` | Best scores stored offline per category and difficulty, overall best, storage keys | 6 |
| `features/results/presentation/results_controller_test.dart` | New-best logic, same round saved only once, no user, overall best refresh, scoreboard error with warning, 10 s timeout | 10 |
| `features/results/presentation/results_screen_test.dart` | Score count-up, "New best!" badge, confetti rules, reduced motion, warning, saving hint, Scoreboard button | 7 |
| `features/results/presentation/widgets/confetti_test.dart` | Confetti plays once for 2 s and stops; same seed gives the same particles | 2 |
| `features/scoreboard/data/in_memory_scoreboard_repository_test.dart` | Top 20, highest first, category filter, stream updates | 3 |
| `features/scoreboard/domain/score_entry_test.dart` | `toMap`/`fromMap` round trip | 3 |
| `features/scoreboard/presentation/scoreboard_providers_test.dart` | Category filter provider | 1 |
| `features/scoreboard/presentation/scoreboard_screen_test.dart` | Ranking order, medals, filter, "(you)" marker, empty state, loading, error + Retry, reduced motion | 10 |
| `accessibility_test.dart` | Text contrast, tap target size and labels on the main screens in light and dark mode, including red/green feedback colours after the animation | 14 |
| `android_manifest_test.dart` | Release manifest declares the INTERNET permission; app label is QuizRush | 2 |
| `app_flow_test.dart` | End to end: guest signs in, plays a full round, sees Results and the scoreboard | 1 |
| **Total** | | **194** |

Helpers (not tests): `test/helpers/quiz_flow.dart`, `test/helpers/test_app.dart`.

## 5. Line coverage

Command used (PowerShell, from the project root, after `flutter test --coverage`). It reads `coverage/lcov.info`, keeps the current `SF:` file name, stores that file's `LF:` (lines found) and `LH:` (lines hit), then adds them up per folder under `lib/`. Coverage % = LH / LF x 100. The overall line is the sum of all rows (I cross-checked it with a second Python script).

```powershell
$f=@{};$c=$null;foreach($l in Get-Content coverage/lcov.info){if($l.StartsWith('SF:')){$c=$l.Substring(3).Replace('\','/');$f[$c]=@(0,0)}elseif($l.StartsWith('LH:')){$f[$c][0]=[int]$l.Substring(3)}elseif($l.StartsWith('LF:')){$f[$c][1]=[int]$l.Substring(3)}};$f.GetEnumerator()|Group-Object{$p=$_.Key.Split('/');if($p[1]-eq'features'){"lib/features/"+$p[2]}else{"lib/"+$p[1]}}|ForEach-Object{$h=($_.Group|%{$_.Value[0]}|Measure-Object -Sum).Sum;$t=($_.Group|%{$_.Value[1]}|Measure-Object -Sum).Sum;'{0} {1}/{2} {3:N1}%' -f $_.Name,$h,$t,(100*$h/$t)}
```

| Folder | Lines hit / found | Coverage |
|---|---:|---:|
| `lib/app` | 55 / 58 | 94.8 % |
| `lib/core` | 176 / 177 | 99.4 % |
| `lib/features/auth` | 140 / 142 | 98.6 % |
| `lib/features/categories` | 60 / 60 | 100.0 % |
| `lib/features/home` | 28 / 28 | 100.0 % |
| `lib/features/quiz` | 311 / 314 | 99.0 % |
| `lib/features/results` | 180 / 186 | 96.8 % |
| `lib/features/scoreboard` | 115 / 115 | 100.0 % |
| **Overall (45 files in lcov)** | **1065 / 1080** | **98.6 %** |

Important: the 98.6 % only counts files that the tests load. These files are
**never imported by any test**, so `lcov.info` does not list them and they have
0 % real coverage:

| File | Why it is not covered |
|---|---|
| `lib/features/auth/data/firebase_auth_repository.dart` (106 lines) | Needs a real Firebase backend. Tested manually in the Firebase step. |
| `lib/features/scoreboard/data/firestore_scoreboard_repository.dart` (61 lines) | Needs Cloud Firestore. Tested manually in the Firebase step. |
| `lib/main.dart` (23 lines) | Starts Firebase and `SharedPreferences`; tests start the app through `test_app.dart` instead. |

Other files missing from `lcov.info` (`constants.dart`, `difficulty.dart`,
`auth_repository.dart`, `scoreboard_repository.dart`) hold only constants, an
enum or abstract interfaces, so they have no executable lines.

Files below 100 % (small gaps): `app/auth_gate.dart` 6/7, `app/providers.dart`
22/24, `auth/presentation/login_screen.dart` 57/59,
`quiz/presentation/quiz_screen.dart` 104/106,
`quiz/presentation/quiz_controller.dart` 63/64,
`results/presentation/results_screen.dart` 85/89,
`results/presentation/widgets/confetti.dart` 44/46, `core/widgets/timer_ring.dart` 59/60.

## 6. Manual test checklist

Not yet run on a device. The owner fills in the Result column (Pass / Fail +
note). Firebase is now connected, but the Firebase rows are still "Not run yet".

| # | Step | Expected | Result |
|---|---|---|---|
| 1 | Install the release APK (`build/app/outputs/flutter-apk/app-release.apk`) on an Android phone and open it | Splash screen, then Login; app name and icon read "QuizRush" | Not run yet |
| 2 | Tap "Play as guest" (Firebase) | Home opens with a guest name such as "Player-A1B2" | Not run yet |
| 3 | Register a new account with email, password (6+ chars) and display name (Firebase) | Home opens with the display name | Not run yet |
| 4 | Sign out, then sign in with a wrong password | Friendly error message, no crash | Not run yet |
| 5 | Play > pick a category > pick a difficulty | Quiz opens at once; questions load over the internet (release APK, so the INTERNET permission works) | Not run yet |
| 6 | Answer a question | Correct answer shown for 1 s (green; wrong choice red), then the next question slides in | Not run yet |
| 7 | Do nothing for 15 s | Timer ring runs down and turns red at 5 s; timeout counts as wrong and shows the correct answer | Not run yet |
| 8 | Answer 3 correct in a row | Score chip shows the streak; the 3rd answer includes the x1.5 bonus | Not run yet |
| 9 | Press Back during a quiz | "Quit this round?" dialog; Stay keeps playing, Quit returns to Categories | Not run yet |
| 10 | Finish 10 questions | Results: score counts up, accuracy, best streak; "New best!" and confetti on a new best or accuracy of 70 % or more | Not run yet |
| 11 | Open Scoreboard from Results or Home (Firebase) | Your score is listed, marked "(you)", top 3 have medals; the category filter works | Not run yet |
| 12 | Start two rounds quickly, one right after the other | Second request waits for the 5 s rate limit; no crash or repeated questions | Not run yet |
| 13 | Turn on flight mode, then start a round | Friendly offline message and a Retry button; turning flight mode off and tapping Retry works | Not run yet |
| 14 | After one online round, switch on flight mode and open Home | Home still shows the saved best score (stored locally) | Not run yet |
| 15 | Covered by `trivia_api_test.dart` (code 5). Manual: run the web preview and the phone on the same Wi-Fi (same public IP) and start rounds on both within 5 s | Friendly "busy, try again" message, not an error dump | Not run yet |
| 16 | Switch the phone to dark mode | All screens readable; answer feedback colours still clear | Not run yet |
| 17 | Turn on TalkBack and play one question | Answer buttons read their text and state (correct / wrong); timer reads the seconds left; scoreboard medals read the rank | Not run yet |
| 18 | Turn on "Remove animations" in Android settings | No confetti, no shake; score appears at once; the quiz still works | Not run yet |
| 19 | Rotate the phone / use a large font size | Nothing overflows or becomes unreadable | Not run yet |

## 7. Known gaps

- The two Firebase repositories and `main.dart` have no automated tests (see
  section 5). Rows 2, 3, 4 and 11 of the checklist cover them in the Firebase step.
- The Firestore security rules (`firestore.rules`) are not tested by code; they
  were deployed on 2026-12-07 (they compiled without errors) and are to be checked by hand in the console Rules Playground (not yet done).
- Nothing is tested against the real Open Trivia DB (it is rate limited and
  the answers change); the real network is covered only by manual rows 5 and 12 to 15.
- Open known limitations of the app are in [bug_list.md](bug_list.md).
