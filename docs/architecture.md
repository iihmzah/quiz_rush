# QuizRush architecture

This page shows how the code is organised. Three diagrams: the layers, which provider depends on which,
and what happens when the player answers one question. Every name below exists in `lib/`.

Words used here:

- **Provider** (Riverpod): a box that creates one object (or one piece of state) and shares it with every screen that asks for it.
- **Repository**: a class that hides where data comes from (internet, Firebase, phone storage). Screens never talk to the internet directly.
- **Controller / Notifier**: a class that holds the state of a screen and the rules that change it.

## 1. Layers

Each arrow means "uses". A layer only talks to the layer below it. Widgets contain no business logic (project rule in `CLAUDE.md`).

```mermaid
flowchart TD
    subgraph UI["Presentation (widgets)"]
        Screens["Screens: Login, Home, Categories, Quiz, Results, Scoreboard"]
    end
    subgraph State["Providers and controllers (Riverpod)"]
        QC["QuizController (quizControllerProvider)"]
        RC["ResultsController (resultsControllerProvider)"]
        AC["AuthController + authStateProvider"]
        SP["topScoresProvider + scoreboardFilterProvider"]
        CP["categoriesProvider + selectedDifficultyProvider"]
    end
    subgraph Repos["Repositories / data classes"]
        TA["TriviaApi"]
        CA["CategoriesApi"]
        BS["BestScoresStore"]
        STS["SessionTokenStore"]
        AR["AuthRepository"]
        SR["ScoreboardRepository"]
    end
    subgraph Ext["Outside world"]
        OTDB["Open Trivia DB (internet)"]
        FB["Firebase Auth + Cloud Firestore"]
        PREFS["SharedPreferences (phone storage)"]
    end
    MEM["In-memory fakes (used by tests only)"]

    Screens --> QC
    Screens --> RC
    Screens --> AC
    Screens --> SP
    Screens --> CP
    QC --> TA
    RC --> BS
    RC --> AR
    RC --> SR
    AC --> AR
    SP --> SR
    CP --> CA
    TA --> OTDB
    TA --> STS
    CA --> OTDB
    STS --> PREFS
    BS --> PREFS
    AR -.->|"final step"| FB
    SR -.->|"final step"| FB
    AR --> MEM
    SR --> MEM
```

Inside every feature the folders are `data/` (talks to outside), `domain/` (plain models and rules, no Flutter) and `presentation/` (screens and providers).

Why this split: the rules (scoring, the 10-question round) can be unit-tested without a screen, and the data source can be swapped
(real Firebase or in-memory) without touching the screens. The app uses the Firebase classes by default (`lib/app/providers.dart`, after `Firebase.initializeApp` in `main.dart`); tests swap in the in-memory fakes with provider overrides.

## 2. Provider dependency graph

All shared objects are created in `lib/app/providers.dart`. An arrow `A --> B` means "A reads B".

```mermaid
flowchart LR
    prefs["sharedPreferencesProvider (overridden in main())"]
    http["httpClientProvider"]
    thr["requestThrottleProvider (ONE for the whole app)"]
    tok["sessionTokenStoreProvider"]
    trivia["triviaApiProvider"]
    catApi["categoriesApiProvider"]
    best["bestScoresStoreProvider"]
    auth["authRepositoryProvider"]
    board["scoreboardRepositoryProvider"]

    quiz["quizControllerProvider"]
    results["resultsControllerProvider"]
    overall["overallBestProvider"]
    authState["authStateProvider"]
    authCtl["authControllerProvider"]
    cats["categoriesProvider"]
    top["topScoresProvider"]
    filter["scoreboardFilterProvider"]

    tok --> prefs
    best --> prefs
    trivia --> http
    trivia --> thr
    trivia --> tok
    catApi --> http
    catApi --> thr
    quiz --> trivia
    results --> best
    results --> auth
    results --> board
    overall --> best
    authState --> auth
    authCtl --> auth
    cats --> catApi
    top --> board
    top --> filter
```

Notes:

- `requestThrottleProvider` is shared by `triviaApiProvider` and `categoriesApiProvider`, so the categories request and the questions request
  also wait for each other (Open Trivia DB allows 1 request per 5 seconds).
- `sharedPreferencesProvider` throws on purpose until `main()` overrides it with the loaded instance. Tests override it with a fake.
- `main.dart` sets `retry: (_, _) => null` on the `ProviderScope`. Riverpod 3 would otherwise retry a failed provider by itself, which could
  break the 5-second rule.
- Tests replace any provider with `overrideWithValue`; that is how the 194 tests run without internet or Firebase.

## 3. Sequence: one answered question

The player taps an answer. `QuizController` (file `lib/features/quiz/presentation/quiz_controller.dart`) scores it, shows the
feedback for 1 second, then moves on.

```mermaid
sequenceDiagram
    actor P as Player
    participant W as QuestionCard / AnswerButton
    participant C as QuizController
    participant R as QuizRound
    participant S as pointsFor (scoring.dart)
    participant UI as QuizScreen

    Note over C: A Timer.periodic(1 s) counts secondsLeft down
    P->>W: taps an answer
    W->>C: answer(choice)
    C->>C: ignore if feedback != null (double tap guard)
    C->>R: recordAnswer(answer, secondsLeft)
    R->>S: pointsFor(correct, secondsLeft, newStreak)
    S-->>R: points (10 + secondsLeft, x1.5 from 3rd in a row)
    R-->>C: new round (score, streak) + points
    C->>C: cancel the countdown (stays stopped during the 1 s reveal), state = QuizInProgress(feedback set)
    C-->>UI: new state
    UI-->>P: button turns green or red (shake if wrong), points line appears
    Note over C: Timer(1 s) = feedbackDuration
    C->>C: _next()
    alt it was the 10th question
        C-->>UI: QuizFinished(round)
        UI->>UI: save once, open Results
    else more questions
        C-->>UI: QuizInProgress(next question, secondsLeft = 15)
        UI-->>P: next card slides in (AnimatedSwitcher)
        C->>C: restart the 1 s countdown for the new question
    end
```

If the player does nothing, the countdown reaches 0 and `_onTick` calls the same `_resolve` with `selected: null`, so a timeout follows the same path as a wrong answer.

## 4. Other flows worth knowing

- **Starting a round:** Categories calls `QuizController.start` -> `TriviaApi.fetchQuestions` -> (token if needed) -> throttled request -> `response_code` handling -> `QuizInProgress`.
  Details are in [viva_guide.md](viva_guide.md), section 4.
- **Saving a finished round:** `QuizScreen` listens for `QuizFinished` and calls `ResultsController.save` once. It saves the best score locally
  (`BestScoresStore.saveIfBest`) and submits to the scoreboard. A scoreboard failure becomes a warning, never a crash.
- **Login or Home:** `AuthGate` watches `authStateProvider`. Signed out gives `LoginScreen`, signed in gives `HomeScreen`.
  Signing out changes the stream, so Login appears by itself.
