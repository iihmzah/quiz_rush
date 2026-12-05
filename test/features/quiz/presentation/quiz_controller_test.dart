import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quiz_rush/app/providers.dart';
import 'package:quiz_rush/core/network/request_throttle.dart';
import 'package:quiz_rush/features/categories/domain/category.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_controller.dart';
import 'package:quiz_rush/features/quiz/presentation/quiz_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _category = Category(9, 'General Knowledge');
const _offline = 'No internet connection. Check your connection and try again.';
const _noResults =
    'Not enough questions for this category and difficulty. Try another combination.';

// 10 questions whose correct answer is always 'A'.
String _questionsJson() => jsonEncode({
  'response_code': 0,
  'results': List.generate(
    10,
    (i) => {
      'type': 'multiple',
      'difficulty': 'easy',
      'category': 'General%20Knowledge',
      'question': 'Question%20$i%3F',
      'correct_answer': 'A',
      'incorrect_answers': ['B', 'C', 'D'],
    },
  ),
});

String _tokenJson() => jsonEncode({'response_code': 0, 'token': 'T1'});

http.Response _happy(Uri url) => http.Response(
  url.path.endsWith('api_token.php') ? _tokenJson() : _questionsJson(),
  200,
);

/// Container whose TriviaApi talks to a MockClient. Must be created inside
/// the fakeAsync zone so its timers are fake too.
ProviderContainer _makeContainer(
  SharedPreferences prefs, {
  http.Response Function(Uri url) respond = _happy,
  List<Uri>? log,
}) {
  final client = MockClient((req) async {
    log?.add(req.url);
    return respond(req.url);
  });
  final container = ProviderContainer.test(
    retry: (_, _) => null,
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      httpClientProvider.overrideWithValue(client),
      // A real throttle would leave a 5 s timer pending (rule tested in Task 4).
      requestThrottleProvider.overrideWithValue(
        RequestThrottle(minInterval: Duration.zero),
      ),
    ],
  );
  // Keep the controller listened so Riverpod doesn't pause/dispose it.
  container.listen(quizControllerProvider, (_, _) {});
  return container;
}

/// Lets the fake HTTP requests (microtasks + zero-length timers) finish.
void _settle(FakeAsync async) {
  async.flushMicrotasks();
  async.elapse(Duration.zero);
  async.flushMicrotasks();
}

QuizInProgress _inProgress(ProviderContainer c) =>
    c.read(quizControllerProvider) as QuizInProgress;

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('start goes Loading then InProgress with 15 s on question 0', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      expect(c.read(quizControllerProvider), isA<QuizIdle>());

      c.read(quizControllerProvider.notifier).start(_category, Difficulty.easy);
      expect(c.read(quizControllerProvider), isA<QuizLoading>());

      _settle(async);
      final s = _inProgress(c);
      expect(s.secondsLeft, 15);
      expect(s.feedback, isNull);
      expect(s.round.currentIndex, 0);
      expect(s.round.score, 0);
      expect(s.round.questions, hasLength(10));
    });
  });

  test('tick counts down: after 3 s secondsLeft is 12', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      c.read(quizControllerProvider.notifier).start(_category, Difficulty.easy);
      _settle(async);

      async.elapse(const Duration(seconds: 3));
      expect(_inProgress(c).secondsLeft, 12);
    });
  });

  test(
    'correct answer at 12 s gives 22 points, then next question after 1 s',
    () {
      fakeAsync((async) {
        final c = _makeContainer(prefs);
        final controller = c.read(quizControllerProvider.notifier);
        controller.start(_category, Difficulty.easy);
        _settle(async);
        async.elapse(const Duration(seconds: 3));

        controller.answer('A');
        var s = _inProgress(c);
        expect(s.feedback, isNotNull);
        expect(s.feedback!.selected, 'A');
        expect(s.feedback!.correctAnswer, 'A');
        expect(s.feedback!.isCorrect, isTrue);
        expect(s.feedback!.points, 22);
        expect(s.round.score, 22);

        // The clock is stopped while the correct answer is shown.
        async.elapse(const Duration(milliseconds: 999));
        s = _inProgress(c);
        expect(s.feedback, isNotNull);
        expect(s.secondsLeft, 12);
        expect(s.round.currentIndex, 0);

        async.elapse(const Duration(milliseconds: 1));
        s = _inProgress(c);
        expect(s.feedback, isNull);
        expect(s.round.currentIndex, 1);
        expect(s.secondsLeft, 15);
      });
    },
  );

  test('timeout after 15 s is a wrong answer with selected == null', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      c.read(quizControllerProvider.notifier).start(_category, Difficulty.easy);
      _settle(async);

      async.elapse(const Duration(seconds: 14));
      expect(_inProgress(c).feedback, isNull);
      expect(_inProgress(c).secondsLeft, 1);

      async.elapse(const Duration(seconds: 1));
      final s = _inProgress(c);
      expect(s.secondsLeft, 0);
      expect(s.feedback, isNotNull);
      expect(s.feedback!.selected, isNull);
      expect(s.feedback!.isCorrect, isFalse);
      expect(s.feedback!.points, 0);
      expect(s.feedback!.correctAnswer, 'A');
      expect(s.round.score, 0);

      async.elapse(const Duration(seconds: 1));
      expect(_inProgress(c).round.currentIndex, 1);
      expect(_inProgress(c).secondsLeft, 15);
    });
  });

  test('taps during feedback are ignored: scored once, advances once', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      final controller = c.read(quizControllerProvider.notifier);
      controller.start(_category, Difficulty.easy);
      _settle(async);

      controller.answer('A'); // 10 + 15 = 25
      controller.answer('A');
      controller.answer('B');
      expect(_inProgress(c).round.score, 25);
      expect(_inProgress(c).feedback!.selected, 'A');

      async.elapse(const Duration(seconds: 1));
      expect(_inProgress(c).round.currentIndex, 1);
      expect(_inProgress(c).round.score, 25);

      // No second "advance" timer is pending: one more second only ticks.
      async.elapse(const Duration(seconds: 1));
      expect(_inProgress(c).round.currentIndex, 1);
      expect(_inProgress(c).secondsLeft, 14);
    });
  });

  test('a tap after the timeout is ignored', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      final controller = c.read(quizControllerProvider.notifier);
      controller.start(_category, Difficulty.easy);
      _settle(async);

      async.elapse(const Duration(seconds: 15));
      controller.answer('A');
      expect(_inProgress(c).feedback!.selected, isNull);
      expect(_inProgress(c).round.score, 0);
    });
  });

  test('answering all 10 questions finishes the round', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      final controller = c.read(quizControllerProvider.notifier);
      controller.start(_category, Difficulty.easy);
      _settle(async);

      for (var i = 0; i < 10; i++) {
        controller.answer('A');
        async.elapse(const Duration(seconds: 1));
      }
      final s = c.read(quizControllerProvider);
      expect(s, isA<QuizFinished>());
      final round = (s as QuizFinished).round;
      expect(round.correctCount, 10);
      // 25 + 25, then streak bonus: floor(25 * 1.5) = 37 for the other 8.
      expect(round.score, 25 + 25 + 8 * 37);

      // Nothing keeps ticking after the end.
      async.elapse(const Duration(seconds: 30));
      expect(c.read(quizControllerProvider), same(s));
    });
  });

  test('API error becomes QuizError with the user-facing message', () {
    fakeAsync((async) {
      final c = _makeContainer(
        prefs,
        respond: (url) => url.path.endsWith('api_token.php')
            ? http.Response(_tokenJson(), 200)
            : http.Response(
                jsonEncode({'response_code': 1, 'results': []}),
                200,
              ),
      );
      c.read(quizControllerProvider.notifier).start(_category, Difficulty.hard);
      _settle(async);

      final s = c.read(quizControllerProvider);
      expect(s, isA<QuizError>());
      expect((s as QuizError).message, _noResults);
    });
  });

  test('offline becomes QuizError with the offline message', () {
    fakeAsync((async) {
      final c = _makeContainer(
        prefs,
        respond: (_) => throw const SocketException('offline'),
      );
      c.read(quizControllerProvider.notifier).start(_category, Difficulty.easy);
      _settle(async);

      expect((c.read(quizControllerProvider) as QuizError).message, _offline);
    });
  });

  test('retry re-runs the last start with the same category/difficulty', () {
    fakeAsync((async) {
      final log = <Uri>[];
      var failQuestions = true;
      final c = _makeContainer(
        prefs,
        log: log,
        respond: (url) {
          if (url.path.endsWith('api_token.php')) {
            return http.Response(_tokenJson(), 200);
          }
          if (failQuestions) {
            return http.Response(
              jsonEncode({'response_code': 1, 'results': []}),
              200,
            );
          }
          return http.Response(_questionsJson(), 200);
        },
      );
      final controller = c.read(quizControllerProvider.notifier);
      controller.start(_category, Difficulty.medium);
      _settle(async);
      expect(c.read(quizControllerProvider), isA<QuizError>());

      failQuestions = false;
      controller.retry();
      expect(c.read(quizControllerProvider), isA<QuizLoading>());
      _settle(async);
      expect(c.read(quizControllerProvider), isA<QuizInProgress>());

      final last = log.last;
      expect(last.queryParameters['category'], '9');
      expect(last.queryParameters['difficulty'], 'medium');
    });
  });

  test(
    'start is ignored while loading (double tap sends one request each)',
    () {
      fakeAsync((async) {
        final log = <Uri>[];
        final c = _makeContainer(prefs, log: log);
        final controller = c.read(quizControllerProvider.notifier);
        controller.start(_category, Difficulty.easy);
        controller.start(_category, Difficulty.easy);
        _settle(async);

        expect(c.read(quizControllerProvider), isA<QuizInProgress>());
        // One token request + one questions request, not two of each.
        expect(log, hasLength(2));
      });
    },
  );

  test('disposing mid-round cancels timers (no errors afterwards)', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      final controller = c.read(quizControllerProvider.notifier);
      controller.start(_category, Difficulty.easy);
      _settle(async);
      async.elapse(const Duration(seconds: 2));
      controller.answer('A'); // feedback timer pending too

      c.dispose();
      async.elapse(const Duration(seconds: 30));
      expect(async.periodicTimerCount, 0);
      expect(async.nonPeriodicTimerCount, 0);
    });
  });

  test('disposing while loading does not touch the dead controller', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      c.read(quizControllerProvider.notifier).start(_category, Difficulty.easy);
      c.dispose();
      _settle(async);
      async.elapse(const Duration(seconds: 30));
      expect(async.periodicTimerCount, 0);
    });
  });

  test('quit stops the clock; start again gives a fresh round', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      final controller = c.read(quizControllerProvider.notifier);
      controller.start(_category, Difficulty.easy);
      _settle(async);
      controller.answer('A');
      async.elapse(const Duration(seconds: 1));
      expect(_inProgress(c).round.score, 25);

      controller.quit();
      expect(c.read(quizControllerProvider), isA<QuizIdle>());
      expect(async.periodicTimerCount, 0);
      async.elapse(const Duration(seconds: 20));
      expect(c.read(quizControllerProvider), isA<QuizIdle>());

      controller.start(_category, Difficulty.easy);
      _settle(async);
      final s = _inProgress(c);
      expect(s.round.score, 0);
      expect(s.round.currentIndex, 0);
      expect(s.round.streak, 0);
      expect(s.secondsLeft, 15);

      // Only one clock runs: 1 s later we lost exactly 1 s.
      async.elapse(const Duration(seconds: 1));
      expect(_inProgress(c).secondsLeft, 14);
    });
  });

  test('quit while loading drops the late API result', () {
    fakeAsync((async) {
      final c = _makeContainer(prefs);
      final controller = c.read(quizControllerProvider.notifier);
      controller.start(_category, Difficulty.easy);
      controller.quit();
      _settle(async);
      expect(c.read(quizControllerProvider), isA<QuizIdle>());
    });
  });
}
