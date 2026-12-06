import 'package:material_ui/material_ui.dart';

import '../../../../app/constants.dart';
import '../../../../core/widgets/answer_button.dart';
import '../../domain/question.dart';
import '../quiz_state.dart';

/// Which colour [answer] gets. During the reveal the correct answer is
/// green, a wrong choice red and the rest dimmed; a timeout (selected null)
/// therefore shows only green.
AnswerVisualState answerVisualState(String answer, AnswerFeedback? feedback) {
  if (feedback == null) return AnswerVisualState.idle;
  if (answer == feedback.correctAnswer) return AnswerVisualState.correct;
  if (answer == feedback.selected) return AnswerVisualState.wrong;
  return AnswerVisualState.dimmed;
}

/// The feedback line under the answers. [streak] is the streak after this
/// answer: from [streakThreshold] on the points included the x1.5 bonus.
String feedbackMessage(AnswerFeedback feedback, {required int streak}) {
  if (feedback.isCorrect) {
    final bonus = streak >= streakThreshold ? ' (x1.5 streak)' : '';
    return 'Correct! +${feedback.points} points$bonus';
  }
  if (feedback.selected == null) {
    return 'Time is up! The answer was ${feedback.correctAnswer}';
  }
  return 'Wrong. The answer was ${feedback.correctAnswer}';
}

/// Question text on a card plus its four answer buttons.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.question,
    required this.feedback,
    required this.onAnswer,
  });

  final Question question;

  /// Non-null during the 1 s reveal; the buttons are then not tappable.
  final AnswerFeedback? feedback;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    final answers = question.answers; // already shuffled once in the data layer
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              question.text,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < answers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AnswerButton(
              text: answers[i],
              index: i + 1,
              total: answers.length,
              state: answerVisualState(answers[i], feedback),
              // Second guard next to the controller's: no taps during reveal.
              onTap: feedback == null ? () => onAnswer(answers[i]) : null,
            ),
          ),
      ],
    );
  }
}
