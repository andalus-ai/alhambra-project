/// Stable opaque identity for one schedule within the Project domain.
final class ProjectScheduleId {
  ProjectScheduleId(String value) : value = _normalize(value, 'value');

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Stable opaque identity for a task within one schedule.
final class ProjectScheduleTaskId {
  ProjectScheduleTaskId(String value) : value = _normalize(value, 'value');

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleTaskId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Opaque schedule revision assigned by the authoritative host.
final class ProjectScheduleRevision {
  ProjectScheduleRevision(String value) : value = _normalize(value, 'value');

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleRevision && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Opaque task revision assigned by the authoritative host.
final class ProjectScheduleTaskRevision {
  ProjectScheduleTaskRevision(String value)
      : value = _normalize(value, 'value');

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleTaskRevision && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

String _normalize(String value, String argumentName) {
  final normalized = value.trim();
  if (normalized.isEmpty) {
    throw ArgumentError.value(
      value,
      argumentName,
      'must not be empty',
    );
  }
  return normalized;
}
