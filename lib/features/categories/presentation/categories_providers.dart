import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../quiz/domain/difficulty.dart';
import '../domain/category.dart';

/// Category list for the picker. An `Err` is thrown as [UserFacingException]
/// so the screen's `AsyncError` carries text it can show directly.
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final result = await ref.watch(categoriesApiProvider).fetchCategories();
  return switch (result) {
    Ok(:final value) => value,
    Err(:final message) => throw UserFacingException(message),
  };
});

/// Difficulty chosen on the categories screen.
class DifficultyNotifier extends Notifier<Difficulty> {
  @override
  Difficulty build() => Difficulty.medium;

  void select(Difficulty difficulty) => state = difficulty;
}

final selectedDifficultyProvider =
    NotifierProvider<DifficultyNotifier, Difficulty>(DifficultyNotifier.new);
