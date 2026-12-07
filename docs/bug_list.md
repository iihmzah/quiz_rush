# QuizRush bug list (Stage 3A)

Only real problems are listed here. They come from the code reviews written
down during development and from `git log`. Nothing is invented. See
[test_report.md](test_report.md) for the test numbers.

Severity: **High** = the app breaks for users, **Medium** = wrong or confusing
behaviour in some cases, **Low** = small or cosmetic, **Test defect** = the code
was fine but a test would not have caught a break.

## 1. Defects found and fixed

| ID | Title | Severity | Found by | Steps to reproduce | Cause | Fix commit | Status |
|---|---|---|---|---|---|---|---|
| BUG-01 | Registering reported failure after the account was created | Medium | Code review (Task 6) | Register a new email. If the second step (saving the display name / profile) fails, the app shows an error although the account now exists. Trying again would be expected to say "email already in use" (expected behaviour from how Firebase works, not observed). | `registerWithEmail` created the account and then put the profile step inside the same error handling, so a later failure turned the whole call into `Err`. | `25cb0ee` fix(auth): don't report failure after account creation succeeds | Fixed |
| BUG-02 | Saving results or signing in could stay on "loading" forever | Medium | Code review (Task 7) | Make the repository throw an unexpected error while saving a result or signing in. The screen keeps its spinner and never shows an error. | `ResultsController.save` and `AuthController._run` did not turn a thrown error into an error state. | `fd9a09e` fix(state): never leave save or sign-in stuck in loading | Fixed |
| BUG-03 | Retry after a failed save was skipped | Medium | Code review (Task 7) | Make the first save fail, then call save again for the same round. Nothing happens. | The "already saved this round" marker was set before the work started, so it stayed set after a failure. | `fd9a09e` (same commit as BUG-02) | Fixed |
| BUG-04 | Quiz could be left under Results when the last question timed out during the quit dialog | Medium | Implementer's own test (Task 10), caught before the first commit, so it never appeared in review or git history | Press Back to open "Quit this round?" and wait until the last question's 15 s ends. Results would have opened with the Quiz screen left below it, so Back would have returned to a dead quiz. | The dialog close popped one route without checking whether the screen was still on top. | `102abe8` feat(ui): add quiz and results screens with animations (fixed in the same commit; test "round ending while the quit dialog is open still opens Results") | Fixed |
| BUG-05 | Default difficulty was Easy, the design says Medium | Low | Code review (Task 9) | Open the category screen: Easy is selected. `docs/design.md` says Medium. | The provider default did not follow the approved design. | `1832a76` fix(ui): open quiz immediately, test start() and best score | Fixed |
| BUG-06 | Release APK had no INTERNET permission | High | Release-build check (INTERNET permission was only in the debug/profile manifests) | Build `flutter build apk --release` and open a category. Every request would fail with the offline message. | The INTERNET permission was only in the debug/profile manifests that Flutter generates, not in the main manifest used by release builds. | `5ffb579` feat(release): accessibility pass, app icon, splash and release build (test `android_manifest_test.dart` guards it) | Fixed |
| BUG-07 | Release build ran out of memory | Low (build only) | Task 13 release build | Run `flutter build apk --release` on an 8 GB machine. Gradle fails with an out-of-memory error. | `android/gradle.properties` asked for `-Xmx8G`, more than the machine could give. | `5ffb579` (heap lowered to 2 GB) | Fixed |
| BUG-08 | Two requests could reach the server less than 5 s apart | Medium | Final code review | Not observed; found by reading the code. If one request is slow (for example 2 s on a weak network), the next one still started 5 s after the first STARTED, so the server could see them only 3 s apart and answer code 5 ("busy"). | `RequestThrottle` counted the 5 s from the start of the previous request, not from its end. | `17e5ede` fix(api): space Open Trivia DB requests after completion and report rate limits on token calls (test "the 5 s gap is counted from when the previous request FINISHED") | Fixed |
| BUG-09 | Rate limit on the token request showed the generic error | Low | Final code review | Not observed; reproduced in a test. If the token request or token reset answers code 5, the app said "Something went wrong" instead of "The quiz server is busy". | `_requestNewToken` and `_resetToken` treated every non-zero code the same. | `17e5ede` (same commit as BUG-08; tests "code 5 on the token request / reset -> busy message") | Fixed |
| BUG-10 | Long silent wait while questions load | Low | Final code review | Start a round without a stored token: the screen only says "Getting questions…" for 5-15 s (token, maybe reset, then questions, 5 s apart), which can look frozen. | The loading view did not explain the rate-limit wait. | `1857f52` feat(ui): explain loading wait and add Home-to-Categories logo Hero | Fixed |
| BUG-11 | Home could show the e-mail name instead of the chosen display name after registering | Medium | Final code review | Not observed yet; expected from how Firebase works. Register with a display name: Home may show the part of the e-mail before `@`. | The repository listened to Firebase `authStateChanges`, which fires before the display name is saved and not again when the profile changes. | `53dbd26` fix(auth): refresh profile after registration via userChanges | Fixed (checked on a Samsung Galaxy A24 (SM-A245F, Android 16) on 2026-12-07: manual row 3 passed) |

## 2. Test defects found and fixed

These did not break the app, but the tests would have stayed green if the code
had been broken. They were found in code review and strengthened.

| ID | Title | Severity | Found by | What was wrong | Fix commit | Status |
|---|---|---|---|---|---|---|
| TD-01 | Status colours not pinned (Task 8) | Test defect | Code review | Dark text `#1B1B1F` on correct / wrong / streak colours was never tested. | `2eade1a` test(ui): pin status colours, timer ring lifecycle and shake trigger | Fixed |
| TD-02 | Timer ring lifecycle and colour untested (Task 8) | Test defect | Code review | Nothing checked that the ring restarts per question, stops, or changes colour at 10 s / 5 s. | `2eade1a` | Fixed |
| TD-03 | Shake rule untested (Task 8) | Test defect | Code review | Nothing checked that an answer button shakes only when it turns wrong. | `2eade1a` | Fixed |
| TD-04 | Category tap test passed without starting a quiz (Task 9) | Test defect | Code review | The test would still pass if tapping a category did not call `start()`. | `1832a76` | Fixed |
| TD-05 | Home best score only tested when empty (Task 9) | Test defect | Code review | The saved best score on Home was never checked. | `1832a76` | Fixed |
| TD-06 | Scoreboard error state and Retry untested (Task 11) | Test defect | Code review | No test showed the error message or that Retry reloads. | `4ff212d` test(scoreboard): cover error state and retry | Fixed |
| TD-07 | Accessibility test measured colours before the animation (Task 13) | Test defect | Code review | The test did not wait for the answer animation, so the red and green feedback backgrounds were never measured for contrast. | `5b0552f` test(a11y): measure feedback colours after the animation | Fixed |

## 3. Open known limitations

These were noted by reviewers, accepted for this project, and are believed to still be true in
the current code (most were re-checked against the code; LIM-08, LIM-11 and LIM-13 come from review notes only). None blocks normal use.

| ID | Limitation | Severity | Where | Notes |
|---|---|---|---|---|
| LIM-01 | Only `FirebaseException` is caught; another exception type (for example `PlatformException`) would escape the repository and show the generic message from the controller. | Low | `firebase_auth_repository.dart`, `firestore_scoreboard_repository.dart` | Controllers already catch everything (BUG-02 fix), so the UI does not hang. |
| LIM-02 | `signOut` is not wrapped in error handling. | Low | `firebase_auth_repository.dart` | Sign-out rarely fails. |
| LIM-03 | `firestore.rules` only checks `uid` and `score` (0 to 400). Other fields such as `displayName` length are not validated. | Low | `firestore.rules` | Fine for a course project; add checks before a public release. |
| LIM-04 | Retrying after a local-save failure can create a duplicate scoreboard entry, and a timed-out Firestore write may still land later. | Low | `results_controller.dart` | Rare; needs a save failure followed by a retry. |
| LIM-05 | Retrying after only the scoreboard upload failed loses the "New best!" badge. | Low | `results_controller.dart` | The score is still saved locally. |
| LIM-06 | `feedbackMessage` repeats the streak rule (x1.5 from 3) in the UI instead of reading it from the answer feedback. | Low | `question_card.dart` | Change the rule in two places if it ever changes. |
| LIM-07 | The quit-dialog close pops exactly one route, which is fragile if the screen structure changes. | Low | `quiz_screen.dart` | Covered by tests today. |
| LIM-08 (from review notes) | Double-tapping a button on Results can open the next screen twice. | Low | `results_screen.dart` | Cosmetic; Back returns normally. |
| LIM-09 | Answer buttons have no ink ripple (the coloured container hides it). | Low | `core/widgets/answer_button.dart` | Colour and icon feedback still work. |
| LIM-10 | `TimerRing` reads its duration only on first build; the 5 s / 10 s colour thresholds are fixed numbers. | Low | `core/widgets/timer_ring.dart` | The app always uses 15 s. |
| LIM-11 (from review notes) | Email validator is forgiving: `a@b.` is accepted. | Low | `validators.dart` | Firebase rejects bad addresses on submit. |
| LIM-12 | Web manifest said `quiz_rush` as the name. | Low | `web/manifest.json` | **Fixed** in the final review ("docs: final review fixes"): name and short name are now "QuizRush". |
| LIM-13 (from review notes) | Test gaps: no tests for reduced-motion in the quiz screen, Play again then finish then Home, or double-tap on Results. | Low | `test/` | Core flows are covered by `app_flow_test.dart`. |
| LIM-14 | Firebase repositories and `main.dart` have no automated tests. | Medium | see test report section 5 | Open: these classes still have no automated tests. They were checked by hand on a phone (2026-12-07, all 19 manual checks passed). |

## 4. Improvements from the final review (not bugs)

| ID | Improvement | Where | Commit |
|---|---|---|---|
| IMP-01 | Second real Hero flight: the logo flies from Home to Categories (and back). Before, the logo Hero never flew because Login and Home share one route. | `core/widgets/app_logo.dart`, `categories_screen.dart` (test "logo flies from Home to Categories (Hero)") | `1857f52` |
