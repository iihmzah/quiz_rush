import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_rush/features/results/presentation/widgets/confetti.dart';

void main() {
  testWidgets('plays once for 2 s and then stops (no repeating ticker)', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(width: 300, height: 600, child: Confetti()),
      ),
    );

    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 1999));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 2));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  test('particles are the same for the same seed', () {
    final a = confettiParticles(seed: 42, count: 60);
    final b = confettiParticles(seed: 42, count: 60);
    expect(a, hasLength(60));
    expect(a.map((p) => p.x), b.map((p) => p.x));
    expect(a.map((p) => p.delay).every((d) => d >= 0 && d < 0.5), isTrue);
  });
}
