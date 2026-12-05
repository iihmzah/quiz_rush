/// Decodes text requested with `encode=url3986` from Open Trivia DB
/// (e.g. `What%20is%20%22Pi%22%3F` -> `What is "Pi"?`).
String decodeTriviaText(String encoded) => Uri.decodeComponent(encoded);
