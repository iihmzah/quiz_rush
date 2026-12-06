import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/router.dart';
import 'package:quiz_rush/app/theme.dart';
import 'package:quiz_rush/core/widgets/answer_button.dart';
import 'package:quiz_rush/core/widgets/app_logo.dart';
import 'package:quiz_rush/core/widgets/error_retry_view.dart';
import 'package:quiz_rush/core/widgets/score_chip.dart';
import 'package:quiz_rush/core/widgets/timer_ring.dart';

// The ruled hex, written literally so changing onStatusColor fails the tests.
const darkInk = Color(0xFF1B1B1F);

Widget wrap(Widget child, {bool reduceMotion = false, ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? lightTheme(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

Widget answer(AnswerVisualState state, {VoidCallback? onTap}) =>
    AnswerButton(text: 'Paris', index: 2, total: 4, state: state, onTap: onTap);

Color boxColor(WidgetTester tester) {
  final box = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
  return (box.decoration! as BoxDecoration).color!;
}

double shakeDx(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(const Key('answer-shake')))
    .transform
    .getTranslation()
    .x;

Finder ringPaint() => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter.runtimeType.toString() == '_RingPainter',
);

// The painter class is private, so read its fields dynamically.
double ringRemaining(WidgetTester tester) =>
    (tester.widget<CustomPaint>(ringPaint()).painter! as dynamic).remaining
        as double;

Color ringColor(WidgetTester tester) =>
    (tester.widget<CustomPaint>(ringPaint()).painter! as dynamic).color
        as Color;

void main() {
  test('Routes and QuizColors', () {
    expect(Routes.quiz, '/quiz');
    for (final s in [lightTheme().colorScheme, darkTheme().colorScheme]) {
      expect(s.correct, const Color(0xFF2EB872));
      expect(s.wrong, const Color(0xFFE5484D));
      expect(s.streak, const Color(0xFFFFB020));
    }
  });

  group('AnswerButton', () {
    testWidgets('semantics label per state', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(answer(AnswerVisualState.idle)));
      expect(find.bySemanticsLabel('Answer 2 of 4: Paris'), findsOneWidget);
      await tester.pumpWidget(wrap(answer(AnswerVisualState.correct)));
      expect(
        find.bySemanticsLabel('Answer 2 of 4: Paris, correct'),
        findsOneWidget,
      );
      await tester.pumpWidget(wrap(answer(AnswerVisualState.wrong)));
      expect(
        find.bySemanticsLabel('Answer 2 of 4: Paris, wrong'),
        findsOneWidget,
      );
      handle.dispose();
    });

    for (final theme in [lightTheme(), darkTheme()]) {
      testWidgets('colours and icons (${theme.brightness.name})', (
        tester,
      ) async {
        final scheme = theme.colorScheme;
        await tester.pumpWidget(
          wrap(answer(AnswerVisualState.correct), theme: theme),
        );
        expect(boxColor(tester), scheme.correct);
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        expect(
          tester.widget<Icon>(find.byIcon(Icons.check_circle)).color,
          darkInk,
        );
        expect(tester.widget<Text>(find.text('Paris')).style!.color, darkInk);
        await tester.pumpWidget(
          wrap(answer(AnswerVisualState.wrong), theme: theme),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(boxColor(tester), scheme.wrong);
        expect(find.byIcon(Icons.cancel), findsOneWidget);
        expect(tester.widget<Icon>(find.byIcon(Icons.cancel)).color, darkInk);
        expect(tester.widget<Text>(find.text('Paris')).style!.color, darkInk);
        await tester.pump(const Duration(milliseconds: 400));
      });
    }

    testWidgets('idle taps, dimmed does not', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        wrap(answer(AnswerVisualState.idle, onTap: () => taps++)),
      );
      await tester.tap(find.text('Paris'));
      expect(taps, 1);
      await tester.pumpWidget(
        wrap(answer(AnswerVisualState.dimmed, onTap: () => taps++)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Paris'));
      expect(taps, 1);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        0.5,
      );
    });

    testWidgets('shakes when it becomes wrong', (tester) async {
      await tester.pumpWidget(wrap(answer(AnswerVisualState.idle)));
      expect(shakeDx(tester), 0);
      await tester.pumpWidget(wrap(answer(AnswerVisualState.wrong)));
      await tester.pump(const Duration(milliseconds: 50));
      expect(shakeDx(tester).abs(), greaterThan(0));
      await tester.pump(const Duration(milliseconds: 400));
      expect(shakeDx(tester).abs(), lessThan(0.001));
    });

    testWidgets('shakes only on the transition into wrong', (tester) async {
      await tester.pumpWidget(wrap(answer(AnswerVisualState.idle)));
      await tester.pumpWidget(wrap(answer(AnswerVisualState.wrong)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(shakeDx(tester).abs(), lessThan(0.001));
      // Rebuild while still wrong: must not shake again.
      await tester.pumpWidget(wrap(answer(AnswerVisualState.wrong)));
      await tester.pump(const Duration(milliseconds: 50));
      expect(shakeDx(tester).abs(), lessThan(0.001));
      // Other states never shake.
      for (final state in [
        AnswerVisualState.correct,
        AnswerVisualState.dimmed,
      ]) {
        await tester.pumpWidget(wrap(answer(AnswerVisualState.idle)));
        await tester.pumpWidget(wrap(answer(state)));
        await tester.pump(const Duration(milliseconds: 50));
        expect(shakeDx(tester).abs(), lessThan(0.001));
      }
    });

    testWidgets('no shake with disableAnimations', (tester) async {
      await tester.pumpWidget(
        wrap(answer(AnswerVisualState.idle), reduceMotion: true),
      );
      await tester.pumpWidget(
        wrap(answer(AnswerVisualState.wrong), reduceMotion: true),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(shakeDx(tester), 0);
    });
  });

  group('TimerRing', () {
    Widget ring(int left, {int index = 0, bool running = false}) => TimerRing(
      secondsLeft: left,
      totalSeconds: 15,
      questionIndex: index,
      running: running,
    );

    testWidgets('shows seconds and semantics', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(ring(7)));
      expect(find.text('7'), findsOneWidget);
      expect(find.bySemanticsLabel('7 seconds left'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('restarts on new question, stops when not running', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(ring(15, running: true)));
      expect(ringRemaining(tester), 1.0);
      await tester.pump(const Duration(seconds: 3));
      expect(ringRemaining(tester), closeTo(0.8, 0.02));

      // New question: back to a full ring.
      await tester.pumpWidget(wrap(ring(15, index: 1, running: true)));
      expect(ringRemaining(tester), 1.0);
      await tester.pump(const Duration(seconds: 3));
      expect(ringRemaining(tester), closeTo(0.8, 0.02));

      // Stopped: value stays put and no ticker is scheduled.
      await tester.pumpWidget(wrap(ring(12, index: 1)));
      final frozen = ringRemaining(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(ringRemaining(tester), frozen);
      expect(tester.binding.transientCallbackCount, 0);

      // Resume continues from the same point.
      await tester.pumpWidget(wrap(ring(12, index: 1, running: true)));
      await tester.pump(const Duration(seconds: 3));
      expect(ringRemaining(tester), closeTo(frozen - 0.2, 0.02));
    });

    testWidgets('dispose stops the ticker while running', (tester) async {
      await tester.pumpWidget(wrap(ring(15, running: true)));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(const SizedBox());
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('colour: correct > 10 s, streak <= 10 s, wrong <= 5 s', (
      tester,
    ) async {
      final scheme = lightTheme().colorScheme;
      for (final (left, expected) in [
        (11, scheme.correct),
        (10, scheme.streak),
        (6, scheme.streak),
        (5, scheme.wrong),
        (0, scheme.wrong),
      ]) {
        await tester.pumpWidget(wrap(ring(left)));
        expect(ringColor(tester), expected, reason: '$left s left');
      }
    });
  });

  group('ScoreChip', () {
    testWidgets('streak only from 3', (tester) async {
      await tester.pumpWidget(wrap(const ScoreChip(score: 40, streak: 2)));
      expect(find.textContaining('🔥'), findsNothing);
      expect(find.textContaining('Score 40'), findsOneWidget);
      expect(find.bySemanticsLabel('Score 40'), findsOneWidget);
      await tester.pumpWidget(wrap(const ScoreChip(score: 60, streak: 3)));
      expect(find.bySemanticsLabel('Score 60, streak 3'), findsOneWidget);
      expect(find.textContaining('🔥 3'), findsOneWidget);
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(ScoreChip),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, const Color(0xFFFFB020));
      expect(
        tester.widget<Text>(find.textContaining('🔥 3')).style!.color,
        darkInk,
      );
    });
  });

  testWidgets('ErrorRetryView calls onRetry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      wrap(ErrorRetryView(message: 'No internet', onRetry: () => retries++)),
    );
    expect(find.text('No internet'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('AppLogo shows name and label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(const AppLogo()));
    expect(find.text('QuizRush'), findsOneWidget);
    expect(find.bySemanticsLabel('QuizRush logo'), findsOneWidget);
    handle.dispose();
  });
}
