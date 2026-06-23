sealed class Result<T, E> {
  const Result();

  bool get isOk => this is Ok<T, E>;
  bool get isErr => this is Err<T, E>;

  R match<R>({
    required R Function(T value) ok,
    required R Function(E error) err,
  }) => switch (this) {
    Ok<T, E>(:final value) => ok(value),
    Err<T, E>(:final error) => err(error),
  };

  Result<U, E> map<U>(U Function(T value) mapper) => switch (this) {
    Ok<T, E>(:final value) => Ok<U, E>(mapper(value)),
    Err<T, E>(:final error) => Err<U, E>(error),
  };

  Result<T, F> mapErr<F>(F Function(E error) mapper) => switch (this) {
    Ok<T, E>(:final value) => Ok<T, F>(value),
    Err<T, E>(:final error) => Err<T, F>(mapper(error)),
  };

  Result<U, E> andThen<U>(Result<U, E> Function(T value) mapper) =>
      switch (this) {
        Ok<T, E>(:final value) => mapper(value),
        Err<T, E>(:final error) => Err<U, E>(error),
      };

  Future<Result<U, E>> andThenAsync<U>(
    Future<Result<U, E>> Function(T value) mapper,
  ) async => switch (this) {
    Ok<T, E>(:final value) => mapper(value),
    Err<T, E>(:final error) => Err<U, E>(error),
  };
}

final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);

  final T value;
}

final class Err<T, E> extends Result<T, E> {
  const Err(this.error);

  final E error;
}
