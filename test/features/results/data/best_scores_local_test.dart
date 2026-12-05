import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_rush/features/quiz/domain/difficulty.dart';
import 'package:quiz_rush/features/results/data/best_scores_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<BestScoresStore> makeStore() async {
    SharedPreferences.setMockInitialValues({});
    return BestScoresStore(await SharedPreferences.getInstance());
  }

  test('empty store returns 0', () async {
    final store = await makeStore();
    expect(store.bestFor(9, Difficulty.easy), 0);
    expect(store.overallBest, 0);
  });

  test('saving a first score stores it and returns true', () async {
    final store = await makeStore();
    expect(await store.saveIfBest(9, Difficulty.easy, 120), isTrue);
    expect(store.bestFor(9, Difficulty.easy), 120);
    expect(store.overallBest, 120);
  });

  test('lower or equal score returns false and keeps best', () async {
    final store = await makeStore();
    await store.saveIfBest(9, Difficulty.easy, 120);
    expect(await store.saveIfBest(9, Difficulty.easy, 90), isFalse);
    expect(await store.saveIfBest(9, Difficulty.easy, 120), isFalse);
    expect(store.bestFor(9, Difficulty.easy), 120);
  });

  test('categories and difficulties are tracked separately', () async {
    final store = await makeStore();
    await store.saveIfBest(9, Difficulty.easy, 120);
    expect(await store.saveIfBest(10, Difficulty.easy, 50), isTrue);
    expect(await store.saveIfBest(9, Difficulty.hard, 30), isTrue);
    expect(store.bestFor(10, Difficulty.easy), 50);
    expect(store.bestFor(9, Difficulty.hard), 30);
  });

  test('overall best is the max across categories', () async {
    final store = await makeStore();
    await store.saveIfBest(9, Difficulty.easy, 120);
    await store.saveIfBest(10, Difficulty.easy, 50);
    expect(store.overallBest, 120);
    await store.saveIfBest(10, Difficulty.medium, 200);
    expect(store.overallBest, 200);
  });

  test('uses the documented keys', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await BestScoresStore(prefs).saveIfBest(9, Difficulty.easy, 70);
    expect(prefs.getInt('best_9_easy'), 70);
    expect(prefs.getInt('best_overall'), 70);
  });
}
