# QuizRush demo script (2:00)

Goal: show the main flow, the animations and one clever technical point in two minutes. Practise it twice with a stopwatch.

## Before you start (not part of the 2:00)

- Release APK installed (`build/app/outputs/flutter-apk/app-release.apk`) or `flutter run` on the phone. Phone on Wi-Fi, sound off.
- Be signed out so Login is the first screen.
- Do one practice round first so the question session token already exists. This makes the first real load quicker.
- Remember: Firebase is not connected yet, so the scoreboard only shows rounds played in this app run. Say so honestly if asked.
- Backup plan: if the internet fails, show the offline message and Retry (that is a feature too).

## Timed script

| Time | What to show | What to say |
|---|---|---|
| 0:00-0:15 | Login screen with the logo. Tap **Play as guest**. The logo flies to Home (Hero animation). | "This is QuizRush, a timed trivia game made with Flutter and Riverpod. Questions come from the Open Trivia DB web API. I will play as a guest. Notice the logo flying to the next screen, that is a Hero animation." |
| 0:15-0:30 | Home. Point at "Your best score". Tap **Play**, leave Medium selected, tap a category. | "Home shows my best score, saved on the phone with shared_preferences. I pick a difficulty and a category. The category list is also loaded from the API." |
| 0:30-0:40 | "Getting questions..." spinner, then the first question. | "The API allows only one request every 5 seconds, so a request throttle makes the app wait its turn instead of failing. It also uses a session token so I do not get repeated questions." |
| 0:40-1:05 | Answer the first question correctly. Show the green button and points line. Answer the second wrongly on purpose: red button, shake, correct one in green. | "I have 15 seconds per question. The ring is only decoration; the real countdown is a timer inside the controller, so the score never depends on animation frames. Correct is green, wrong is red and shakes, and the right answer shows for one second before the next question slides in." |
| 1:05-1:20 | Answer 2-3 more quickly, get three correct in a row. Point at the flame on the score chip and the "(x1.5 streak)" text. | "Score is 10 points plus the seconds left. From the third correct answer in a row it is multiplied by 1.5. Three instant answers give 25, 25 and 37." |
| 1:20-1:35 | Let one question run out (or tap Back to show **Quit this round?**, then Stay). | "If time runs out it counts as wrong. Back asks before quitting, and the clock keeps running behind the dialog so it cannot be used to pause." |
| 1:35-1:50 | Finish the round quickly (answer the rest). Results: score counts up, confetti. | "At the end the score counts up and confetti plays for a new best or 70 percent accuracy. The score chip flew over from the quiz screen with a Hero animation. Everything is saved once, even if the screen rebuilds." |
| 1:50-2:00 | Tap **Scoreboard**: rows slide in, your row marked "(you)". | "The scoreboard shows the top 20 with a category filter. Right now it uses a local in-memory fake; the Firestore version and its security rules are written and get switched on once the Firebase project is connected. 189 automated tests pass with 98.6 percent line coverage. Thank you." |

## If you run out of time

Cut, in this order: the Back / Quit demonstration, the deliberate wrong answer, the category filter.

## If something goes wrong

| Problem | What to do |
|---|---|
| "The quiz server is busy" | Say "this is the rate limit handling" and tap **Retry** after 5 seconds. |
| No internet | Show the offline message and Retry, then switch to a mobile hotspot. |
| App crashes | Restart it, tell them tests cover the flow (`test/app_flow_test.dart` plays a full round), and show the test report. |
