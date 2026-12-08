CREATE UNIQUE INDEX IF NOT EXISTS user_roles_one_active_assignment_uq
  ON trhub.user_roles (user_id, role_id)
  WHERE revoked_at IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS user_permissions_one_active_grant_uq
  ON trhub.user_permissions (user_id, permission_id)
  WHERE revoked_at IS NULL;

COMMENT ON INDEX trhub.user_roles_one_active_assignment_uq IS
  'Prevents duplicate active assignment of the same system role to one account while preserving revoked history.';

COMMENT ON INDEX trhub.user_permissions_one_active_grant_uq IS
  'Prevents duplicate active direct permission grants while preserving revoked history.';
