import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/constants.dart';
import '../../../app/providers.dart';
import '../../../core/errors/result.dart';
import '../../auth/domain/user_profile.dart';
import '../../quiz/domain/quiz_round.dart';
import '../../scoreboard/data/scoreboard_repository.dart';
import '../../scoreboard/domain/score_entry.dart';

/// Shown when the best score could not be written to this phone.
const localSaveErrorMessage = "Couldn't save your score on this phone.";

/// Best score across all categories, shown on Home.
/// [ResultsController.save] invalidates it so Home shows the new value.
final overallBestProvider = Provider<int>(
  (ref) => ref.watch(bestScoresStoreProvider).overallBest,
);

/// Progress of saving a finished round.
sealed class SaveStatus {
  const SaveStatus();
}

final class SaveIdle extends SaveStatus {
  const SaveIdle();
}

final class Saving extends SaveStatus {
  const Saving();
}

/// Done. [warning] is set when the online scoreboard failed (local best is
/// still saved), so the screen can show it without blocking the player.
final class Saved extends SaveStatus {
  const Saved({required this.isNewBest, this.warning});
  final bool isNewBest;
  final String? warning;
}

/// Saves a finished round locally (best score) and to the scoreboard.
class ResultsController extends Notifier<SaveStatus> {
  QuizRound? _savedRound; // the results screen may call save() on rebuild

  @override
  SaveStatus build() => const SaveIdle();

  /// Never throws and never stays on [Saving]: every problem ends in
  /// [Saved.warning]. After a failure the same round may be saved again.
  Future<void> save(QuizRound round) async {
    if (identical(round, _savedRound)) return; // same round: nothing to do
    _savedRound = round;
    state = const Saving();

    // Read everything before the first await (the ref may be gone later).
    final bestScores = ref.read(bestScoresStoreProvider);
    final user = ref.read(authRepositoryProvider).currentUser;
    final scoreboard = ref.read(scoreboardRepositoryProvider);

    var isNewBest = false;
    String? localWarning;
    try {
      isNewBest = await bestScores.saveIfBest(
        round.category.id,
        round.difficulty,
        round.score,
      );
    } catch (_) {
      // e.g. a PlatformException from SharedPreferences.
      localWarning = localSaveErrorMessage;
    }
    if (!ref.mounted) return;
    ref.invalidate(overallBestProvider);

    String? scoreboardWarning;
    // Not signed in: the score only counts locally.
    if (user != null) {
      scoreboardWarning = await _submit(scoreboard, round, user);
      if (!ref.mounted) return;
    }

    // Let a retry with the same round run again if anything went wrong.
    if (localWarning != null || scoreboardWarning != null) _savedRound = null;
    // The local message wins: the scoreboard text claims the phone has it.
    state = Saved(
      isNewBest: isNewBest,
      warning: localWarning ?? scoreboardWarning,
    );
  }

  // Returns null on success, otherwise the warning to show.
  Future<String?> _submit(
    ScoreboardRepository scoreboard,
    QuizRound round,
    UserProfile user,
  ) async {
    try {
      final result = await scoreboard
          .submit(
            ScoreEntry(
              id: '', // the repository assigns the real id
              uid: user.uid,
              displayName: user.displayName,
              score: round.score,
              accuracy: round.accuracy,
              bestStreak: round.bestStreak,
              categoryId: round.category.id,
              categoryName: round.category.name,
              difficulty: round.difficulty,
              createdAt: DateTime.now(),
            ),
          )
          // Firestore's add() never completes while offline: stop waiting.
          .timeout(scoreboardSubmitTimeout);
      return switch (result) {
        Ok() => null,
        Err(:final message) => message,
      };
    } catch (_) {
      // TimeoutException, or any exception the repository didn't map.
      return scoreboardErrorMessage;
    }
  }
}

final resultsControllerProvider =
    NotifierProvider<ResultsController, SaveStatus>(ResultsController.new);
