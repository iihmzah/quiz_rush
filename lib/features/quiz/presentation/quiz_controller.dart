import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/constants.dart';
import '../../../app/providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/api_support.dart';
import '../../categories/domain/category.dart';
import '../domain/difficulty.dart';
import '../domain/quiz_round.dart';
import 'quiz_state.dart';

/// Runs one quiz round: loads questions, owns the countdown and the 1 s
/// answer reveal. Widgets only read [quizControllerProvider] and call methods.
///
/// Timer design: the controller owns ONE `Timer.periodic(1 s)` that is the
/// single source of truth for `secondsLeft`. The ring animation in the UI is
/// only cosmetic, so a dropped frame can never change the score.
class QuizController extends Notifier<QuizState> {
  Timer? _tick; // the 1 s countdown
  Timer? _reveal; // waits [feedbackDuration] before the next question
  ({Category category, Difficulty difficulty})? _lastStart; // for retry()

  // Bumped by start/quit. A download that finishes after the player quit or
  // restarted sees a different number and is dropped.
  int _startId = 0;

  @override
  QuizState build() {
    ref.onDispose(_cancelTimers); // leaving the app mid-round: no stray ticks
    return const QuizIdle();
  }

  /// Downloads 10 questions and starts the clock on the first one.
  Future<void> start(Category category, Difficulty difficulty) async {
    // A double tap on Start would otherwise send two token requests.
    if (state is QuizLoading) return;
    _cancelTimers();
    _lastStart = (category: category, difficulty: difficulty);
    final id = ++_startId;
    state = const QuizLoading();

    final api = ref.read(triviaApiProvider);
    final result = await api.fetchQuestions(
      category: category,
      difficulty: difficulty,
    );
    // Controller disposed, or quit/restart happened while we waited.
    if (!ref.mounted || id != _startId) return;

    switch (result) {
      case Ok(:final value) when value.isNotEmpty:
        state = QuizInProgress(
          round: QuizRound.start(
            category: category,
            difficulty: difficulty,
            questions: value,
          ),
          secondsLeft: secondsPerQuestion,
        );
        _startTick();
      case Ok():
        state = const QuizError(noResultsMessage);
      case Err(:final message):
        state = QuizError(message);
    }
  }

  /// The player tapped [choice].
  void answer(String choice) {
    final current = state;
    // Ignored during the 1 s reveal (feedback != null) and outside a round,
    // so a fast double tap can't score twice or skip a question.
    if (current is! QuizInProgress || current.feedback != null) return;
    _resolve(current, selected: choice);
  }

  /// Runs the last [start] again (after an error).
  void retry() {
    final last = _lastStart;
    if (last == null) return;
    unawaited(start(last.category, last.difficulty));
  }

  /// Leaves the round: stops every timer and goes back to [QuizIdle].
  void quit() {
    _cancelTimers();
    _startId++; // ignore a download still in flight
    state = const QuizIdle();
  }

  void _startTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _onTick() {
    final current = state;
    if (current is! QuizInProgress || current.feedback != null) return;
    final left = current.secondsLeft - 1;
    if (left <= 0) {
      // Time is up: counts as a wrong answer with nothing selected.
      _resolve(
        QuizInProgress(round: current.round, secondsLeft: 0),
        selected: null,
      );
    } else {
      state = QuizInProgress(round: current.round, secondsLeft: left);
    }
  }

  // Scores the answer (QuizRound does the maths), stops the clock and shows
  // the correct answer for [feedbackDuration].
  void _resolve(QuizInProgress current, {required String? selected}) {
    _tick?.cancel();
    final result = current.round.recordAnswer(
      answer: selected,
      secondsLeft: current.secondsLeft,
    );
    state = QuizInProgress(
      round: result.round,
      secondsLeft: current.secondsLeft,
      feedback: AnswerFeedback(
        selected: selected,
        correctAnswer: current.round.currentQuestion.correctAnswer,
        isCorrect: result.correct,
        points: result.points,
      ),
    );
    _reveal = Timer(feedbackDuration, _next);
  }

  void _next() {
    final current = state;
    if (current is! QuizInProgress) return;
    if (current.round.isLastQuestion) {
      state = QuizFinished(current.round);
      return;
    }
    state = QuizInProgress(
      round: current.round.advance(),
      secondsLeft: secondsPerQuestion,
    );
    _startTick();
  }

  void _cancelTimers() {
    _tick?.cancel();
    _reveal?.cancel();
    _tick = null;
    _reveal = null;
  }
}

final quizControllerProvider = NotifierProvider<QuizController, QuizState>(
  QuizController.new,
);
