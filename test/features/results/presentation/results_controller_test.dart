import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/errors/result.dart';
import 'package:quiz_rush/features/auth/data/in_memory_auth_repository.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/domain/question.dart';
import 'package:quiz_rush/features/quiz/domain/quiz_round.dart';
import 'package:quiz_rush/features/results/presentation/results_controller.dart';
import 'package:quiz_rush/features/scoreboard/data/scoreboard_repository.dart';
import 'package:quiz_rush/features/scoreboard/domain/score_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _category = Category(9, 'General Knowledge');

/// Scoreboard fake that records submits and can fail on purpose.
class _FakeScoreboard implements ScoreboardRepository {
  _FakeScoreboard({this.failWith});
  final String? failWith;
  final submitted = <ScoreEntry>[];

  @override
  Future<Result<void>> submit(ScoreEntry entry) async {
    submitted.add(entry);
    final message = failWith;
    return message == null ? const Ok(null) : Err(message);
  }

  @override
  Stream<Result<List<ScoreEntry>>> topScores({int? categoryId}) =>
      Stream.value(Ok(submitted));
}

/// Finished round with one correct answer at 12 s left (22 points) out of 2.
QuizRound _round() {
  Question q(int i) => Question(
    text: 'Q$i',
    correctAnswer: 'A',
    incorrectAnswers: const ['B', 'C', 'D'],
    answers: const ['A', 'B', 'C', 'D'],
    difficulty: Difficulty.easy,
    categoryName: 'General Knowledge',
  );
  var round = QuizRound.start(
    category: _category,
    difficulty: Difficulty.easy,
    questions: [q(0), q(1)],
  );
  round = round.recordAnswer(answer: 'A', secondsLeft: 12).round.advance();
  return round.recordAnswer(answer: null, secondsLeft: 0).round;
}

void main() {
  late SharedPreferences prefs;
  late InMemoryAuthRepository auth;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    auth = InMemoryAuthRepository();
  });

  ProviderContainer makeContainer(_FakeScoreboard scoreboard) =>
      ProviderContainer.test(
        retry: (_, _) => null,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          scoreboardRepositoryProvider.overrideWithValue(scoreboard),
        ],
      );

  test(
    'new best: Saved(isNewBest: true), entry submitted for the user',
    () async {
      await auth.signInAnonymously();
      final scoreboard = _FakeScoreboard();
      final c = makeContainer(scoreboard);
      expect(c.read(resultsControllerProvider), isA<SaveIdle>());

      final future = c.read(resultsControllerProvider.notifier).save(_round());
      expect(c.read(resultsControllerProvider), isA<Saving>());
      await future;

      final status = c.read(resultsControllerProvider) as Saved;
      expect(status.isNewBest, isTrue);
      expect(status.warning, isNull);

      expect(scoreboard.submitted, hasLength(1));
      final entry = scoreboard.submitted.single;
      expect(entry.uid, 'user-1');
      expect(entry.displayName, 'Player-USER');
      expect(entry.score, 22);
      expect(entry.accuracy, 0.5);
      expect(entry.bestStreak, 1);
      expect(entry.categoryId, 9);
      expect(entry.categoryName, 'General Knowledge');
      expect(entry.difficulty, Difficulty.easy);
    },
  );

  test('not a new best when the stored best is higher', () async {
    await prefs.setInt('best_9_easy', 100);
    await auth.signInAnonymously();
    final c = makeContainer(_FakeScoreboard());

    await c.read(resultsControllerProvider.notifier).save(_round());
    expect((c.read(resultsControllerProvider) as Saved).isNewBest, isFalse);
  });

  test(
    'scoreboard failure becomes a warning, local best still saved',
    () async {
      await auth.signInAnonymously();
      final c = makeContainer(_FakeScoreboard(failWith: 'Scoreboard offline.'));

      await c.read(resultsControllerProvider.notifier).save(_round());
      final status = c.read(resultsControllerProvider) as Saved;
      expect(status.warning, 'Scoreboard offline.');
      expect(status.isNewBest, isTrue);
      expect(prefs.getInt('best_9_easy'), 22);
    },
  );

  test('saving the same round twice submits only once', () async {
    await auth.signInAnonymously();
    final scoreboard = _FakeScoreboard();
    final c = makeContainer(scoreboard);
    final controller = c.read(resultsControllerProvider.notifier);
    final round = _round();

    await controller.save(round);
    await controller.save(round);
    expect(scoreboard.submitted, hasLength(1));
    expect(c.read(resultsControllerProvider), isA<Saved>());
  });

  test('no signed-in user: local best saved, nothing submitted', () async {
    final scoreboard = _FakeScoreboard();
    final c = makeContainer(scoreboard);

    await c.read(resultsControllerProvider.notifier).save(_round());
    final status = c.read(resultsControllerProvider) as Saved;
    expect(status.isNewBest, isTrue);
    expect(status.warning, isNull);
    expect(scoreboard.submitted, isEmpty);
  });

  test('overallBestProvider refreshes after save', () async {
    final c = makeContainer(_FakeScoreboard());
    expect(c.read(overallBestProvider), 0);

    await c.read(resultsControllerProvider.notifier).save(_round());
    expect(c.read(overallBestProvider), 22);
  });
}
