/// The category of an externally owned schedule assignee.
enum ProjectScheduleAssigneeKind {
  /// A principal managed by the host's identity capability.
  principal,

  /// A resource managed by a host-owned resource capability.
  resource,
}

/// Opaque reference to an externally owned principal or resource.
///
/// This value carries no profile, permission, availability or authorization
/// data. The host resolves and authorizes the reference.
final class ProjectScheduleAssigneeReference {
  ProjectScheduleAssigneeReference({
    required String referenceId,
    required this.kind,
  }) : referenceId = _normalizeReference(referenceId);

  final String referenceId;
  final ProjectScheduleAssigneeKind kind;

  static String _normalizeReference(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        value,
        'referenceId',
        'must not be empty',
      );
    }
    return normalized;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleAssigneeReference &&
          other.referenceId == referenceId &&
          other.kind == kind;

  @override
  int get hashCode => Object.hash(referenceId, kind);
}
