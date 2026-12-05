import '../domain/quiz_round.dart';

/// Everything the quiz screen can show. `sealed` lets the UI `switch` over
/// all cases and the compiler checks none is forgotten.
sealed class QuizState {
  const QuizState();
}

/// No round yet (or the player quit).
final class QuizIdle extends QuizState {
  const QuizIdle();
}

/// Questions are being downloaded.
final class QuizLoading extends QuizState {
  const QuizLoading();
}

/// Loading failed; [message] can be shown as-is.
final class QuizError extends QuizState {
  const QuizError(this.message);
  final String message;
}

/// A question is on screen. [feedback] is non-null during the 1 s reveal.
final class QuizInProgress extends QuizState {
  const QuizInProgress({
    required this.round,
    required this.secondsLeft,
    this.feedback,
  });

  final QuizRound round;
  final int secondsLeft;
  final AnswerFeedback? feedback;
}

/// All questions answered.
final class QuizFinished extends QuizState {
  const QuizFinished(this.round);
  final QuizRound round;
}

/// Result of the last answer, shown while the correct answer is revealed.
class AnswerFeedback {
  const AnswerFeedback({
    required this.selected,
    required this.correctAnswer,
    required this.isCorrect,
    required this.points,
  });

  /// The tapped answer, or null when the timer ran out.
  final String? selected;
  final String correctAnswer;
  final bool isCorrect;
  final int points;
}
