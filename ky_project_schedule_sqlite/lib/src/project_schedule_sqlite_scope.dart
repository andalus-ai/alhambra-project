/// Trusted scope captured from the authenticated host session.
/// Never construct this value from an untrusted request payload.
final class ProjectScheduleSqliteScope {
  ProjectScheduleSqliteScope({required this.tenantId, required this.workspaceId, required this.principalId}) {
    _require(tenantId, 'tenantId');
    _require(workspaceId, 'workspaceId');
    _require(principalId, 'principalId');
  }
  final String tenantId;
  final String workspaceId;
  final String principalId;
  static void _require(String value, String name) {
    if (value.trim().isEmpty) throw ArgumentError.value(value, name, 'must not be empty');
  }
}

typedef ProjectScheduleReadAuthorizer = Future<bool> Function({
  required ProjectScheduleSqliteScope scope,
  required String projectId,
});
