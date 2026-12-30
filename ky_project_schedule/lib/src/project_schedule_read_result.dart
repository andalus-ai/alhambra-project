/// Stable failure categories; adapters must not leak backend exceptions.
enum ProjectScheduleReadFailureCode {
  unavailable,
  invalidQuery,
  accessDenied,
  inconsistentData,
}

/// Explicit result for schedule read operations.
sealed class ProjectScheduleReadResult<T> {
  const ProjectScheduleReadResult();
}

/// A successful read. An empty task list is a valid [ProjectScheduleReadFound].
final class ProjectScheduleReadFound<T> extends ProjectScheduleReadResult<T> {
  const ProjectScheduleReadFound(this.value);

  final T value;
}

/// The requested schedule does not exist in the caller's authorized scope.
final class ProjectScheduleReadNotFound<T> extends ProjectScheduleReadResult<T> {
  const ProjectScheduleReadNotFound();
}

/// A failed read with a stable, non-sensitive category.
final class ProjectScheduleReadFailed<T> extends ProjectScheduleReadResult<T> {
  const ProjectScheduleReadFailed(this.code);

  final ProjectScheduleReadFailureCode code;
}
