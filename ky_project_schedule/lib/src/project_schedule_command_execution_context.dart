/// Host-authenticated scope marker for Project Schedule command execution.
///
/// Implement this interface in the host's authentication/integration layer.
/// The schedule package intentionally does not define tenant, workspace,
/// principal or credential models. Implementations must be created only after
/// the host has authenticated the caller and resolved the authorized scope.
abstract interface class ProjectScheduleAuthenticatedScope {
  /// Opaque host-owned scope handle; never serialize it into a client request.
  Object get opaqueScopeHandle;
}

/// Trusted execution context supplied by the authenticated host boundary.
///
/// This value is separate from [ProjectScheduleCommand]: identifiers carried
/// by a command are resource selectors and concurrency inputs, never proof of
/// caller identity or authorization. Do not deserialize this context from an
/// untrusted request body.
final class ProjectScheduleCommandExecutionContext {
  const ProjectScheduleCommandExecutionContext({
    required this.authenticatedScope,
  });

  /// Host-owned authenticated scope; interpret only in its owning adapter.
  final ProjectScheduleAuthenticatedScope authenticatedScope;
}
