# QuizRush — Data model

This page describes the five core models of QuizRush and how they relate.
The models are plain, immutable Dart classes in each feature's `domain/` folder. DTOs in `data/` convert API/Firestore JSON into them.

## Class diagram

```mermaid
classDiagram
    direction LR

    class Difficulty {
        <<enumeration>>
        easy
        medium
        hard
    }

    class Category {
        +int id
        +String name
    }

    class Question {
        +String text
        +String correctAnswer
        +List~String~ incorrectAnswers
        +List~String~ answers
        +Difficulty difficulty
        +String categoryName
        +bool isCorrect(String answer)
    }

    class QuizRound {
        +Category category
        +Difficulty difficulty
        +List~Question~ questions
        +int currentIndex
        +int score
        +int streak
        +int bestStreak
        +int correctCount
        +int secondsPerQuestion = 15
        +bool isFinished
        +double accuracy
    }

    class ScoreEntry {
        +String id
        +String uid
        +String displayName
        +int score
        +double accuracy
        +int bestStreak
        +int categoryId
        +String categoryName
        +Difficulty difficulty
        +DateTime createdAt
    }

    class UserProfile {
        +String uid
        +String displayName
        +String? email
        +bool isAnonymous
        +DateTime createdAt
    }

    Category "1" --> "*" Question : groups
    QuizRound "*" --> "1" Category : played in
    QuizRound "1" *-- "10" Question : contains
    QuizRound ..> ScoreEntry : produces when finished
    UserProfile "1" --> "*" ScoreEntry : owns
    Question --> Difficulty
    QuizRound --> Difficulty
    ScoreEntry --> Difficulty
```

## Models at a glance

| Model | Lives in | Source | Notes |
|---|---|---|---|
| `Category` | `lib/features/categories/domain/category.dart` | Open Trivia DB `api_category.php` | `id` is the value sent as `category=` in question requests. |
| `Question` | `lib/features/quiz/domain/question.dart` | Open Trivia DB `api.php` | Text is decoded (URL3986/HTML) in the DTO, so the domain model holds clean strings. |
| `QuizRound` | `lib/features/quiz/domain/quiz_round.dart` | Built in memory by the quiz controller | Never stored. It's the state that the Riverpod controller exposes to the UI. |
| `ScoreEntry` | `lib/features/scoreboard/domain/score_entry.dart` | Firestore `scores` collection | Created once when a round ends. |
| `UserProfile` | `lib/features/auth/domain/user_profile.dart` | Firebase Auth + Firestore `users` collection | Anonymous users get a generated `displayName`, for example `Player-4F2A`. |

Best scores are not part of `UserProfile`: they live on the device in `BestScoresStore` (`lib/features/results/data/best_scores_local.dart`, `shared_preferences`).

## Design notes

- **`answers` is stored on `Question`.** The four answers are shuffled **once**, when the DTO becomes a `Question`.
  Shuffling inside a widget would reorder the buttons on every rebuild.
- **`ScoreEntry` copies `displayName` and `categoryName`.** Firestore has no joins. Copying the names lets the scoreboard show a row
  without loading extra documents.
- **`QuizRound` has no `id` and is never saved.** Only the result matters after a round, and it's stored as a `ScoreEntry`.
- **`Difficulty` is an enum, not a String.** The compiler then rejects typos like `"meduim"`. Its `.name` gives the exact value
  the API expects.

## Firestore layout

```
users/{uid}            -> UserProfile fields
scores/{scoreId}       -> ScoreEntry fields (uid points back to users/{uid})
```

Scoreboard query (top 20, optional category filter):

```dart
FirebaseFirestore.instance
    .collection('scores')
    .where('categoryId', isEqualTo: categoryId) // omitted for "All categories"
    .orderBy('score', descending: true)
    .limit(20);
```

Filtering by `categoryId` and sorting by `score` together needs a composite index in Firestore.
On the first run, the console error contains a link that creates it.

## Scoring recap (from CLAUDE.md)

- 10 questions per round, 15 s per question. A timeout counts as a wrong answer and resets the streak.
- A correct answer scores `10 + secondsLeft`.
- From the 3rd correct answer in a row, that question's points are multiplied by **1.5** (rounded down).
- `accuracy = correctCount / questions.length`.
