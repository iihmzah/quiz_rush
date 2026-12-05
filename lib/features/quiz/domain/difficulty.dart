/// Question difficulty. `.name` is exactly the value the API expects.
enum Difficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const Difficulty(this.label);

  /// Human-readable text for the UI.
  final String label;
}
