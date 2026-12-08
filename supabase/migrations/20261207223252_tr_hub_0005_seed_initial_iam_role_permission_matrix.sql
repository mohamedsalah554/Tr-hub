INSERT INTO trhub.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM trhub.system_roles r
JOIN trhub.permissions p ON p.is_active = true
WHERE r.role_key = 'super_admin'
ON CONFLICT (role_id, permission_id) DO NOTHING;

INSERT INTO trhub.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM trhub.system_roles r
JOIN trhub.permissions p
  ON p.permission_key IN (
    'audit.view',
    'iam.accounts.manage',
    'iam.members.manage',
    'iam.members.view'
  )
WHERE r.role_key = 'system_admin'
ON CONFLICT (role_id, permission_id) DO NOTHING;

INSERT INTO trhub.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM trhub.system_roles r
JOIN trhub.permissions p
  ON p.permission_key IN ('audit.view', 'iam.members.view')
WHERE r.role_key = 'deputy_admin'
ON CONFLICT (role_id, permission_id) DO NOTHING;
