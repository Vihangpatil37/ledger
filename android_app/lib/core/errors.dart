/// Sealed `Result<T, E>` and `DomainError` hierarchy for Chai Ledger.
/// Every domain service method returns `Future<Result<T, DomainError>>`.
library;

sealed class Result<T, E> {
  const Result();

  bool get isSuccess => this is Success<T, E>;
  bool get isFailure => this is Failure<T, E>;

  T? get dataOrNull => switch (this) {
        Success(data: final d) => d,
        Failure() => null,
      };

  E? get errorOrNull => switch (this) {
        Success() => null,
        Failure(error: final e) => e,
      };

  R when<R>({
    required R Function(T data) success,
    required R Function(E error) failure,
  }) {
    return switch (this) {
      Success(data: final d) => success(d),
      Failure(error: final e) => failure(e),
    };
  }

  Result<R, E> map<R>(R Function(T data) fn) {
    return switch (this) {
      Success(data: final d) => Success(fn(d)),
      Failure(error: final e) => Failure(e),
    };
  }
}

final class Success<T, E> extends Result<T, E> {
  final T data;
  const Success(this.data);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Success<T, E> && other.data == data);

  @override
  int get hashCode => data.hashCode;

  @override
  String toString() => 'Success($data)';
}

final class Failure<T, E> extends Result<T, E> {
  final E error;
  const Failure(this.error);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Failure<T, E> && other.error == error);

  @override
  int get hashCode => error.hashCode;

  @override
  String toString() => 'Failure($error)';
}

/// Sealed DomainError hierarchy representing distinct failure modes.
sealed class DomainError {
  final String message;
  const DomainError(this.message);

  factory DomainError.validation(String message) = ValidationError;
  factory DomainError.notFound(String message) = NotFoundError;
  factory DomainError.duplicate(String message) = DuplicateError;
  factory DomainError.deleted(String message) = DeletedError;
  factory DomainError.database(String message) = DatabaseError;
  factory DomainError.network(String message) = NetworkError;
  factory DomainError.unauthorized(String message) = UnauthorizedError;
  factory DomainError.invalidState(String message) = InvalidStateError;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == runtimeType &&
          other is DomainError &&
          other.message == message);

  @override
  int get hashCode => runtimeType.hashCode ^ message.hashCode;

  @override
  String toString() => '$runtimeType: $message';
}

final class ValidationError extends DomainError {
  const ValidationError(super.message);
}

final class NotFoundError extends DomainError {
  const NotFoundError(super.message);
}

final class DuplicateError extends DomainError {
  const DuplicateError(super.message);
}

final class DeletedError extends DomainError {
  const DeletedError(super.message);
}

final class DatabaseError extends DomainError {
  const DatabaseError(super.message);
}

final class NetworkError extends DomainError {
  const NetworkError(super.message);
}

final class UnauthorizedError extends DomainError {
  const UnauthorizedError(super.message);
}

final class InvalidStateError extends DomainError {
  const InvalidStateError(super.message);
}
