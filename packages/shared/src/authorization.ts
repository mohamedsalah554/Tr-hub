import type { AccountLifecycle, TechnicalRole } from "./index";

/**
 * Client/domain-side projection of the v1 role-permission rules.
 *
 * This helper is useful for deterministic UI decisions and unit tests only.
 * It is NOT an authorization boundary: protected operations must resolve the
 * actor and effective permissions again on the trusted server/database.
 *
 * V1 deliberately ignores direct user-permission grants. The approved model is
 * active technical-role grants plus server-enforced scope/delegation checks.
 */
export interface PermissionEvaluationInput {
  lifecycle: AccountLifecycle;
  mustChangePassword: boolean;
  assignedRoles: ReadonlyArray<{
    roleKey: TechnicalRole;
    active: boolean;
    revokedAt: string | null;
  }>;
  rolePermissionGrants: ReadonlyArray<{
    roleKey: TechnicalRole;
    permissionKey: string;
    roleActive: boolean;
    permissionActive: boolean;
    revokedAt: string | null;
  }>;
}

export function hasEffectivePermission(
  input: PermissionEvaluationInput,
  permissionKey: string,
): boolean {
  if (input.lifecycle !== "active" || input.mustChangePassword) return false;
  if (!permissionKey.trim()) return false;

  const activeRoles = new Set(
    input.assignedRoles
      .filter((assignment) => assignment.active && assignment.revokedAt === null)
      .map((assignment) => assignment.roleKey),
  );

  return input.rolePermissionGrants.some(
    (grant) =>
      activeRoles.has(grant.roleKey) &&
      grant.roleActive &&
      grant.permissionActive &&
      grant.revokedAt === null &&
      grant.permissionKey === permissionKey,
  );
}
