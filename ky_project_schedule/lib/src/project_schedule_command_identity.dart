/// Stable identifier for one submitted command attempt.
final class ProjectScheduleCommandId {
  ProjectScheduleCommandId(String value) : value = _normalize(value);

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleCommandId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Client-supplied key used by the host to deduplicate retries.
///
/// The host must scope this key to its authenticated tenant/workspace and
/// command boundary; it must not treat the key as an authorization token.
final class ProjectScheduleIdempotencyKey {
  ProjectScheduleIdempotencyKey(String value) : value = _normalize(value);

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleIdempotencyKey && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

String _normalize(String value) {
  final normalized = value.trim();
  if (normalized.isEmpty) {
    throw ArgumentError.value(value, 'value', 'must not be empty');
  }
  return normalized;
}
