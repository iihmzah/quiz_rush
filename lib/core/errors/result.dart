/// Typed outcome of a repository call: either a value or a user-facing message.
sealed class Result<T> {
  const Result();
}

/// Success holding [value].
final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

/// Failure holding a message that is safe to show to the user.
final class Err<T> extends Result<T> {
  const Err(this.message);
  final String message;
}
