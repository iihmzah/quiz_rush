import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/error_retry_view.dart';
import '../../quiz/domain/difficulty.dart';
import '../../quiz/presentation/quiz_controller.dart';
import '../../quiz/presentation/quiz_state.dart';
import 'categories_providers.dart';

/// Pick a difficulty and a category; tapping a category starts the round.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final difficulty = ref.watch(selectedDifficultyProvider);
    // While a round downloads, rows are disabled (API allows 1 request / 5 s).
    final loading = ref.watch(quizControllerProvider) is QuizLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose a category')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Same Hero tag as the Home logo, so the logo flies here on Play.
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Center(child: AppLogo(size: 40)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SegmentedButton<Difficulty>(
              segments: [
                for (final d in Difficulty.values)
                  ButtonSegment(value: d, label: Text(d.label)),
              ],
              selected: {difficulty},
              onSelectionChanged: (s) =>
                  ref.read(selectedDifficultyProvider.notifier).select(s.first),
            ),
          ),
          Expanded(
            child: categories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorRetryView(
                message: error.toString(),
                onRetry: () => ref.invalidate(categoriesProvider),
              ),
              data: (list) => ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final category = list[i];
                  return ListTile(
                    title: Text(category.name),
                    trailing: const Icon(Icons.chevron_right),
                    enabled: !loading,
                    // Not awaited: loading takes 5 s+ (rate limit), so the Quiz screen
                    // shows the loading and error/retry states instead of this list.
                    onTap: () {
                      ref
                          .read(quizControllerProvider.notifier)
                          .start(category, difficulty);
                      Navigator.pushNamed(context, Routes.quiz);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
