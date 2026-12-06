# QuizRush presentation outline (about 10 slides)

Plan for about 8-10 minutes. Keep slides short: the bullets are what is on the slide, the speaker notes are what you say.
Put a screenshot on every slide that has a "Screenshot" line (see the list in the README).

## Slide 1. Title

- QuizRush: a timed trivia app
- Flutter, Riverpod, Open Trivia DB, Firebase
- Your name, course, date

**Speaker notes:** "I built QuizRush, a quiz game where you have 15 seconds per question. I will show what it does, how it is built, and how I tested it."

## Slide 2. The idea and the rules

- 10 questions per round, 15 seconds each, timeout = wrong
- Score = 10 + seconds left, x1.5 from 3 correct in a row
- Correct answer shown for 1 second, then next question
- Screenshot: Quiz screen

**Speaker notes:** "The rules are simple on purpose so I could test them. Example: three instant correct answers give 25, 25 and 37, total 87. A perfect instant round gives 346."

## Slide 3. What the course asks for, and where it is

- Animations: timer ring, shake, slide, two Hero flights (score chip, logo), confetti
- REST API: Open Trivia DB
- State management: Riverpod
- Tests: 194 tests, 98.6 % line coverage
- Docs: README, architecture, user guide, test report, bug list

**Speaker notes:** "These are the graded areas. Each one has its own slide or part of the demo. I will point to the file for each."

## Slide 4. Architecture

- Feature-first folders: `data/`, `domain/`, `presentation/`
- Widgets only read providers; rules live in controllers and domain classes
- Diagram: layers (from `docs/architecture.md`)

**Speaker notes:** "A screen never talks to the internet. It asks a provider, the provider asks a repository. That way I can test the rules without a screen and swap Firebase for a fake."

## Slide 5. State management with Riverpod

- Providers share one HTTP client, one throttle, one token store
- `QuizController` holds a sealed `QuizState`: Idle, Loading, Error, InProgress, Finished
- Tests replace providers with fakes
- Why not `setState`: many screens need the same data

**Speaker notes:** "setState is fine for one widget, like the show-password eye. A quiz round is used by three screens, so it lives in a Riverpod Notifier. `sealed` means the compiler forces the screen to handle every state."

## Slide 6. REST API done carefully

- Questions, categories and a session token from Open Trivia DB
- 1 request per 5 s: `RequestThrottle` queues requests
- `response_code` 0-5 handled; codes 3 and 4 recover once
- Text requested as `url3986` and decoded; answers shuffled once
- Riverpod auto-retry switched off

**Speaker notes:** "The server blocks you if you call too often, so I wrote a queue that starts each request 5 seconds after the previous one finished, and the loading screen says why it can take up to 15 seconds. If the token is unknown or used up I fix it once and try once, never in a loop. Riverpod 3 retries failed providers by itself, and that would break the rule, so I turned it off in main.dart."

## Slide 7. The timer and testing it

- One 1-second `Timer.periodic` in the controller is the truth
- The ring animation is only cosmetic
- Tests use `fakeAsync` / `tester.pump`: 15 seconds in milliseconds
- Screenshot: ring turning amber then red

**Speaker notes:** "If the animation and the score used the same clock, a slow frame could change a score. So the controller counts whole seconds, and the ring just looks nice. In tests I move a fake clock forward instead of waiting."

## Slide 8. Animations

- TimerRing (CustomPainter), answer colour fade + shake, progress bar
- Question slide (AnimatedSwitcher), Hero flights: score chip (Quiz to Results) and logo (Home to Categories)
- Score count-up, confetti, staggered scoreboard rows
- Reduced-motion fallback everywhere

**Speaker notes:** "Simple things use implicit animations like AnimatedContainer. The timer and the shake need an AnimationController. If the phone's 'Remove animations' setting is on, the app skips motion but still works."

## Slide 9. Firebase, storage, accessibility, release

- Firebase connected: anonymous + email sign-in, Firestore scoreboard, security rules
- Connected to Firebase project `quiz-rush-290fc`; tests use in-memory fakes so they need no network
- Best scores in `shared_preferences` (work offline)
- Accessibility: labels, contrast and tap-size tests, not colour alone
- Release APK about 51 MB, signed with the debug key

**Speaker notes:** "Rules allow reading when signed in, creating only your own score from 0 to 400, and never editing or deleting. The debug key is fine for a course; the Play Store would need a proper key."

## Slide 10. Testing, lessons and next steps

- 194 tests all passing, `flutter analyze` clean
- Real bugs found by reviews and tests (`docs/bug_list.md`)
- 98.6 % line coverage of the files the tests load
- Not yet tested automatically: the two Firebase classes and `main.dart`
- Next: connect Firebase, tighten rules, add more tests

**Speaker notes:** "One bug that mattered: the release app had no INTERNET permission, and a test now guards it. What I would improve: test the Firebase classes with the emulator, validate more fields in the rules, and sign the APK with a real key. Thank you, questions?"
