import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/app/router.dart';
import 'package:quiz_rush/app/theme.dart';
import 'package:quiz_rush/core/widgets/answer_button.dart';
import 'package:quiz_rush/core/widgets/app_logo.dart';
import 'package:quiz_rush/core/widgets/error_retry_view.dart';
import 'package:quiz_rush/core/widgets/score_chip.dart';
import 'package:quiz_rush/core/widgets/timer_ring.dart';

Widget wrap(Widget child, {bool reduceMotion = false, ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? lightTheme(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

Widget answer(AnswerVisualState state, {VoidCallback? onTap}) => AnswerButton(
      text: 'Paris',
      index: 2,
      total: 4,
      state: state,
      onTap: onTap,
    );

Color boxColor(WidgetTester tester) {
  final box = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
  return (box.decoration! as BoxDecoration).color!;
}

double shakeDx(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(const Key('answer-shake')))
    .transform
    .getTranslation()
    .x;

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
      testWidgets('colours and icons (${theme.brightness.name})',
          (tester) async {
        final scheme = theme.colorScheme;
        await tester.pumpWidget(
          wrap(answer(AnswerVisualState.correct), theme: theme),
        );
        expect(boxColor(tester), scheme.correct);
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        await tester.pumpWidget(
          wrap(answer(AnswerVisualState.wrong), theme: theme),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(boxColor(tester), scheme.wrong);
        expect(find.byIcon(Icons.cancel), findsOneWidget);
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

    testWidgets('runs, stops and restarts without leaking tickers',
        (tester) async {
      await tester.pumpWidget(wrap(ring(15, running: true)));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(wrap(ring(12, index: 1, running: true)));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(wrap(ring(11, index: 1)));
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('ScoreChip', () {
    testWidgets('streak only from 3', (tester) async {
      await tester.pumpWidget(wrap(const ScoreChip(score: 40, streak: 2)));
      expect(find.textContaining('🔥'), findsNothing);
      expect(find.textContaining('Score 40'), findsOneWidget);
      await tester.pumpWidget(wrap(const ScoreChip(score: 60, streak: 3)));
      expect(find.textContaining('🔥 3'), findsOneWidget);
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
