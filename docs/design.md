# QuizRush — Design (Stage 1B)

This page is the blueprint for the UI. Later stages build exactly what is drawn here.
Terms (round, streak, best streak, accuracy) match [data_model.md](data_model.md).

## Rules the screens show

- 10 questions per round, 15 s per question. A timeout counts as a wrong answer.
- Points for a correct answer: `10 + secondsLeft`. From the 3rd correct answer in a row it is multiplied by 1.5 (rounded down).
- After a choice (or a timeout) the correct answer is shown for 1 s, then the next question slides in.

## Navigation

Plain `Navigator` named routes (no router package). `pushReplacementNamed` is used where the user must not come back
(for example Login to Home), so the back button never returns to a screen that no longer makes sense.

```mermaid
flowchart TD
    Login["Login (/login)"]
    Home["Home (/home)"]
    Categories["Categories (/categories)"]
    Quiz["Quiz (/quiz)"]
    Results["Results (/results)"]
    Scoreboard["Scoreboard (/scoreboard)"]

    Login -->|"Play as guest / sign in / create account"| Home
    Home -->|"Play"| Categories
    Categories -->|"Pick a category"| Quiz
    Quiz -->|"10th question answered"| Results
    Results -->|"Play again (same category and difficulty)"| Quiz
    Results -->|"Scoreboard"| Scoreboard
    Results -->|"Home"| Home
    Home -->|"Scoreboard"| Scoreboard
    Home -->|"Sign out"| Login
```

Back button rules:

- **Quiz:** back (system button or app-bar arrow) opens a "Quit this round?" confirm dialog (Stay / Quit). Quit cancels the
  timer and returns to Categories. Nothing is saved for an unfinished round.
- **Results:** back goes to Home (the round is over, so Quiz and Categories are removed from the stack).
- **Home:** back leaves the app (Login is not kept in the stack).
- **Categories / Scoreboard:** normal back to the previous screen.

## Wireframes

All screens are portrait phone layouts. `[ ... ]` is a button, `( ... )` is a chip or badge, `< >` is an input.

### 1. Login

```
+--------------------------------------+
|                                      |
|              ( LOGO )                |   Hero tag "app-logo"
|              QuizRush                |
|     Fast trivia. Beat the clock.     |
|                                      |
|   [      Play as guest           ]   |   anonymous sign-in
|                                      |
|   ------------- or ----------------  |
|                                      |
|   < Display name >                   |   only in "Create account" mode
|   < Email >                          |
|   < Password >                  (o)  |   (o) = show/hide password
|                                      |
|   !  Wrong password. Try again.      |   error line (hidden if no error)
|                                      |
|   [      Sign in                 ]   |   label is "Create account" in register mode
|                                      |
|   No account yet? Create account     |   toggle sign-in <-> create account
|                                      |
+--------------------------------------+
```

- Buttons show a small spinner and are disabled while a request is running.
- The error line is a friendly message from the repository, never a raw exception.

### 2. Home

```
+--------------------------------------+
|  ( LOGO )  QuizRush        [Sign out]|   Hero tag "app-logo"
|                                      |
|   Hi, Player-4F2A!                   |
|                                      |
|   +------------------------------+   |
|   |  Your best score             |   |
|   |        1 240                 |   |   shows "--" if no round played yet
|   +------------------------------+   |
|                                      |
|   [          Play                ]   |   -> Categories (primary button)
|                                      |
|   [      Scoreboard              ]   |   -> Scoreboard (outlined button)
|                                      |
+--------------------------------------+
```

- The name is the `displayName` from `UserProfile`; guests see the generated `Player-XXXX` name.
- Best score comes from `shared_preferences` (works offline) and is refreshed from the profile when online.

### 3. Categories

```
+--------------------------------------+
|  <-  Choose a category               |
|           ( logo, small )            |   Hero tag "app-logo" (flies in from Home)
|   Difficulty                         |
|   [ Easy | *Medium* | Hard ]         |   segmented control, Medium default
|                                      |
|   +------------------------------+   |
|   | General Knowledge          > |   |
|   +------------------------------+   |
|   | Science: Computers         > |   |   scrollable list,
|   +------------------------------+   |   tap a row to start the round
|   | History                    > |   |
|   +------------------------------+   |
|   | ...                          |   |
|                                      |
+--------------------------------------+

Loading state:                Error state:
+---------------------+      +--------------------------+
|        (  o  )      |      |  Could not load          |
|  Loading categories |      |  categories. Check your  |
|                     |      |  connection.             |
+---------------------+      |        [ Retry ]         |
                             +--------------------------+
```

- While the quiz is loading after a tap, the tapped row shows a spinner and other rows are disabled (stops double taps; the
  API allows only 1 request per 5 s).
- A "no questions" or "wait a few seconds" message appears as a snackbar or inline text with Retry.

### 4. Quiz

```
+--------------------------------------+
|  <-   ( 3 / 10 )        ( 120 + FLAME)|   question counter, score chip
|                                      |   flame shows from streak >= 3 (Hero tag "score-chip")
|            +-----------+             |
|            |    .-.    |             |
|            |   ( 12 )  |             |   timer ring with seconds left
|            |    '-'    |             |
|            +-----------+             |
|                                      |
|   [=========------------------]      |   progress bar (questions done)
|                                      |
|   +------------------------------+   |
|   | Which planet is known as     |   |   question card
|   | the Red Planet?              |   |
|   +------------------------------+   |
|                                      |
|   [  A. Venus                    ]   |
|   [  B. Mars                     ]   |   4 answer buttons
|   [  C. Jupiter                  ]   |   (order shuffled once per question)
|   [  D. Saturn                   ]   |
|                                      |
|   Correct! +22 points  (x1.5 streak) |   feedback line (empty before answering)
|                                      |
+--------------------------------------+
```

- Feedback line examples: `Correct! +17 points`, `Wrong. The answer was Mars`, `Time is up! The answer was Mars`.
- After a choice the correct button turns green, a wrong choice turns red; all buttons are disabled for the 1 s reveal.
- Back button opens the "Quit this round?" confirm (see Navigation).

### 5. Results

```
+--------------------------------------+
|        * confetti falls *            |   only on a new best or accuracy >= 70%
|                                      |
|          ( New best! )               |   badge, only for a new best score
|                                      |
|            ( Score 1240 )            |   score chip, Hero tag "score-chip" (flies in from Quiz)
|              1 240                   |   big score, counts up from 0 (display 36 / w800)
|              points                  |
|                                      |
|   +--------------+ +-------------+   |
|   | Accuracy     | | Best streak |   |
|   |    80 %      | |      5      |   |
|   +--------------+ +-------------+   |
|                                      |
|   ! Score not saved to the           |   warning, only if saving to the
|     scoreboard. You are offline.     |   scoreboard failed
|                                      |
|   [        Play again            ]   |   same category + difficulty -> Quiz
|   [        Scoreboard            ]   |   -> Scoreboard
|   [        Home                  ]   |   -> Home
|                                      |
+--------------------------------------+
```

- Accuracy is `correctCount / questions.length` shown as a percent.
- The score is also saved as a `ScoreEntry`; the warning is shown only when that save fails (the best score stays saved locally).

### 6. Scoreboard

```
+--------------------------------------+
|  <-  Scoreboard                      |
|                                      |
|   Category: [ All categories   v ]   |   filter dropdown
|                                      |
|   [1] (gold)   Mia          1 480    |
|   [2] (silver) Leo          1 310    |   medals for ranks 1-3
|   [3] (bronze) Sam          1 190    |
|    4           Player-4F2A  1 040    |   <- highlighted row with "(you)"
|    5           Ana            980    |      e.g. "Player-4F2A (you)"
|   ...                                |
|                                      |
+--------------------------------------+

Empty state:
+--------------------------------------+
|        (  trophy icon  )             |
|    No scores yet for this category.  |
|    Be the first to play!             |
+--------------------------------------+
```

- Shows the top 20 scores (see the Firestore query in `data_model.md`).
- Each row also shows the category name and difficulty in small text.
- Loading shows a centred spinner; a failed load shows a message with Retry.

## Palette

Light theme uses the exact colours below. Dark theme is `ColorScheme.fromSeed(seedColor: #5B3DF5, brightness: dark)`
plus the same correct / wrong / streak colours. The app follows the phone setting (`ThemeMode.system`).

| Role | Hex | Used for |
|---|---|---|
| Primary | `#5B3DF5` | Main buttons, app bar accents, timer ring, progress bar |
| Secondary / streak | `#FFB020` | Streak flame, score chip highlight, medals accent |
| Correct | `#2EB872` | Right answer button, "Correct!" feedback |
| Wrong | `#E5484D` | Wrong answer button, error lines, low timer |
| Surface | `#F7F6FB` | Screen background, cards (light theme) |

Contrast note (approximate WCAG ratios):

- White text on primary `#5B3DF5` is about 6:1 (passes AA for normal text).
- White text on the status colours (correct, wrong, streak amber) is too weak, so the app uses dark text (`#1B1B1F`) on
  every status colour (answer buttons and the streak chip).
- The right/wrong state is never shown by colour alone: the feedback line also says "Correct" or "Wrong", and the buttons
  get a check or cross icon (helps colour-blind users).

## Typography

Font: Roboto (the Flutter default, so no font files to add).

| Style | Size / weight | Used for |
|---|---|---|
| Display | 36 / w800 | Score on Results, big numbers |
| Title | 22 / w700 | Screen titles, question text |
| Body | 16 / w400 | Lists, answers, feedback line |
| Label | 14 / w600 | Buttons, chips, captions |

## Animations

| Animation | Where | How |
|---|---|---|
| Timer ring | Quiz | `AnimationController` of 15 s drives a circular progress ring; colour is green (correct), amber at 10 s or less, red (wrong) at 5 s or less |
| Answer colour + shake | Quiz | `AnimatedContainer` fades the chosen button to green/red and the correct one to green; a wrong choice also shakes sideways once |
| Progress bar | Quiz | `TweenAnimationBuilder` slides the bar to the next step after each question |
| Question slide | Quiz | `AnimatedSwitcher` slides the old question out and the next one in after the 1 s reveal |
| Hero: score chip | Quiz to Results | Same `Hero` tag "score-chip": the score chip flies into a same-size chip on Results. The big number below it is a separate count-up |
| Hero: logo | Home to Categories | Same `Hero` tag "app-logo": the big Home logo shrinks into the small logo on Categories (and back). Login shares the tag but does not fly: `AuthGate` swaps Login and Home inside one route |
| Score count-up | Results | `TweenAnimationBuilder<int>` counts from 0 to the final score |
| Confetti | Results | Simple falling-pieces animation, played only on a new best or when accuracy is 70% or more |
| Reduced-motion fallback | Everywhere | If `MediaQuery.disableAnimations` is true: no shake, no slide, no confetti, no count-up; changes happen instantly (colours still change, the 1 s reveal stays) |
