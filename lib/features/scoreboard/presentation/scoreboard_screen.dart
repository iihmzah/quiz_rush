import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/failure.dart';
import '../../../core/widgets/error_retry_view.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../categories/presentation/categories_providers.dart';
import '../domain/score_entry.dart';
import 'scoreboard_providers.dart';

const _medals = ['🥇', '🥈', '🥉'];

/// Global leaderboard with a category filter.
class ScoreboardScreen extends ConsumerWidget {
  const ScoreboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scores = ref.watch(topScoresProvider);
    final myUid = ref.watch(authStateProvider).value?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Scoreboard')),
      body: Column(
        children: [
          const _CategoryFilter(),
          Expanded(
            child: scores.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorRetryView(
                message: error is UserFacingException
                    ? error.message
                    : 'Something went wrong. Please try again.',
                onRetry: () => ref.invalidate(topScoresProvider),
              ),
              data: (entries) => entries.isEmpty
                  ? const Center(child: Text('No scores yet — be the first!'))
                  : ListView.builder(
                      itemCount: entries.length,
                      itemBuilder: (context, i) => _ScoreRow(
                        key: ValueKey(entries[i].id),
                        rank: i + 1,
                        entry: entries[i],
                        isMe: entries[i].uid == myUid,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilter extends ConsumerWidget {
  const _CategoryFilter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Without the trivia API (loading/error) only "All categories" is offered,
    // so the scoreboard still works.
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final selected = ref.watch(scoreboardFilterProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          const Text('Category: '),
          Expanded(
            child: DropdownButton<int?>(
              isExpanded: true,
              // Fall back to "All" if the selected id isn't in the list.
              value: categories.any((c) => c.id == selected) ? selected : null,
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('All categories'),
                ),
                for (final c in categories)
                  DropdownMenuItem<int?>(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (id) =>
                  ref.read(scoreboardFilterProvider.notifier).set(id),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    super.key,
    required this.rank,
    required this.entry,
    required this.isMe,
  });

  final int rank;
  final ScoreEntry entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = isMe ? '${entry.displayName} (you)' : entry.displayName;

    final tile = Container(
      color: isMe ? scheme.primaryContainer : null,
      child: ListTile(
        leading: SizedBox(
          width: 40,
          child: Center(
            child: rank <= 3
                ? Semantics(
                    label: 'Rank $rank',
                    excludeSemantics: true,
                    child: Text(
                      _medals[rank - 1],
                      style: const TextStyle(fontSize: 26),
                    ),
                  )
                : Text('$rank', style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        title: Text(name),
        subtitle: Text('${entry.categoryName} · ${entry.difficulty.label}'),
        trailing: Text(
          '${entry.score}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );

    // Staggered fade + slide-in; each row's duration grows with its rank (capped).
    final animate = !MediaQuery.disableAnimationsOf(context);
    final ms = 300 + 40 * (rank - 1).clamp(0, 10);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: animate ? Duration(milliseconds: ms) : Duration.zero,
      curve: Curves.easeOut,
      child: tile,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}
