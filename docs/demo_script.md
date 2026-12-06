# QuizRush demo script (2:00)

Goal: show the main flow, the animations and one clever technical point in two minutes. Practise it twice with a stopwatch.

## Before you start (not part of the 2:00)

- Release APK installed (`build/app/outputs/flutter-apk/app-release.apk`) or `flutter run` on the phone. Phone on Wi-Fi, sound off.
- Be signed out so Login is the first screen.
- Do one practice round first so the question session token already exists. This makes the first real load quicker.
- Firebase is connected: the scoreboard is shared online, so it needs internet and may show other players' scores. Do one practice sign-in beforehand to check it works.
- Backup plan: if the internet fails, show the offline message and Retry (that is a feature too).
- Do not run the web preview and the phone at the same time on one network: they share one public IP, so the server sees both and can answer code 5 ("busy").

## Timed script

Speak about 30 words per 10 seconds. Each row is one thing to do and one or two sentences to say.

| Time | What to show | What to say |
|---|---|---|
| 0:00-0:15 | Login screen. Tap **Play as guest**. | "This is QuizRush, a timed trivia game built with Flutter and Riverpod. Questions come from the Open Trivia DB web API. I will play as a guest." |
| 0:15-0:30 | Home, then tap **Play** and point at the logo flying to the next screen. Keep Medium, tap a category. | "Home shows my best score, saved on the phone. The logo flies over with a Hero. I pick a difficulty and a category from the API." |
| 0:30-0:40 | Spinner "Getting questions..." with the line explaining the wait, then the first question appears. | "The API allows one request per 5 seconds, so the app queues requests and reuses a session token." |
| 0:40-1:05 | Answer question 1 correctly (green). Answer question 2 wrongly on purpose (red, shake, right answer green). | "15 seconds per question. Correct turns green. Wrong turns red and shakes, and the right answer shows for one second before the next question slides in." |
| 1:05-1:25 | Answer the next questions quickly, aiming for 3 correct in a row. Point at the flame on the score chip. | "Points are 10 plus the seconds left. From the third correct answer in a row it is multiplied by 1.5. For example 25, 25, 37." |
| 1:25-1:40 | Tap Back, show **Quit this round?**, tap **Stay**. | "Back asks before quitting. The clock keeps running behind the dialog, so it cannot be used to pause." |
| 1:40-1:50 | Prepared shortcut: show the Results screen of an earlier finished round (or answer fast). Score counts up, confetti, score chip flies in from the quiz screen. | "At the end the score counts up, with confetti for a new best or 70 percent accuracy." |
| 1:50-2:00 | Tap **Scoreboard**: rows slide in. | "The scoreboard shows the top scores. It is stored online in Firebase Firestore. Thank you." |

Tip: you cannot finish ten questions in the time left, so rehearse a shortcut. Either play a full round before the demo and
start the demo from its Results screen, or use a recording of the end of a round. Say honestly which one you used.
Do not mention test numbers here; they are on slide 10 of the presentation.

## If you run out of time

Cut, in this order: the Back / Quit demonstration, the deliberate wrong answer.

## If something goes wrong

| Problem | What to do |
|---|---|
| "The quiz server is busy" | Say "this is the rate limit handling" and tap **Retry** after 5 seconds. Usually caused by a second device on the same network (same public IP), for example the web preview. |
| No internet | Show the offline message and Retry, then switch to a mobile hotspot. |
| App crashes | Restart it, tell them tests cover the flow (`test/app_flow_test.dart` plays a full round), and show the test report. |
