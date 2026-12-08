# IAM Physical Data Dictionary v1.0 — Live Schema Baseline

**Status:** Read-only catalog transcription and design reconciliation draft.  
**Inspected:** 2026-12-08  
**Target:** PostgreSQL 17.12, schema `trhub`  
**Execution status:** Documentation only. No DDL, migration, grant, policy, helper, Auth, or data changes.

## 1. Scope and source of truth
This dictionary records the actual live IAM columns, data types, nullability, defaults, keys, and selected constraints/indexes returned by read-only catalog inspection on 2026-12-08. It is not a replacement for the missing original migrations 0002–0010. Where original migration provenance or business semantics cannot be established from the live catalog, that limitation is explicit.

All 13 live IAM tables currently have RLS enabled. The read-only audit found zero RLS policies and zero direct anon/authenticated table grants. Preserve this fail-closed posture until the authorization implementation gate is passed.

## 2. Database-wide conventions observed
- UUID primary keys generally default to `gen_random_uuid()`.
- Business timestamps use `timestamptz`, generally defaulting to `now()`.
- Calendar membership dates use `date`.
- Usernames use `citext`.
- Actor references point to `trhub.user_accounts(id)`; member subject references point to `trhub.members(id)`.
- Historical foreign keys use `ON DELETE RESTRICT`.
- `created_at/by`, `updated_at/by`, and archive fields are not universally present; do not add them mechanically without a source-approved table standard.
- No credential, password hash, or secret column is exposed in this dictionary.

## 3. Table dictionary

### 3.1 `trhub.members`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| member_code | text | Yes | — | UNIQUE |
| full_name | text | No | — | CHECK trimmed length > 0 |
| phone_primary | text | Yes | — | Self-service allowlist candidate |
| phone_secondary | text | Yes | — | Self-service allowlist candidate |
| membership_reference | text | Yes | — | Protected field |
| joined_at | date | Yes | — | Calendar date |
| status | text | No | 'Active' | CHECK: Active, Inactive, Suspended, Archived |
| notes | text | Yes | — | Restricted administrative field |
| created_at | timestamptz | No | now() | Audit metadata |
| created_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| updated_at | timestamptz | No | now() | Audit metadata |
| updated_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| archived_at | timestamptz | Yes | — | Archived status requires timestamp |
| archived_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |

Indexes: PK(id), UNIQUE(member_code), btree(status), btree(created_by), btree(updated_by), btree(archived_by), GIN full-text search on `to_tsvector('simple', full_name)`.

### 3.2 `trhub.user_accounts`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK; human actor identity |
| member_id | uuid | No | — | UNIQUE FK members(id), RESTRICT |
| username | citext | No | — | UNIQUE; trimmed length 3–64 |
| display_name | text | Yes | — | Presentation label |
| auth_provider | text | No | 'pending' | CHECK: pending, supabase, custom |
| auth_subject | text | Yes | — | UNIQUE; pending requires NULL; supabase/custom require non-NULL |
| account_status | text | No | 'Pending' | CHECK: Pending, Active, Locked, Disabled, Archived |
| must_change_password | boolean | No | true | First-login/password workflow flag |
| last_login_at | timestamptz | Yes | — | |
| created_at | timestamptz | No | now() | |
| created_by | uuid | Yes | — | Self-FK user_accounts(id), RESTRICT |
| updated_at | timestamptz | No | now() | |
| updated_by | uuid | Yes | — | Self-FK user_accounts(id), RESTRICT |
| archived_at | timestamptz | Yes | — | Archived status requires timestamp |
| archived_by | uuid | Yes | — | Self-FK user_accounts(id), RESTRICT |

Indexes: PK(id), UNIQUE(member_id), UNIQUE(username), UNIQUE(auth_subject), btree(account_status), btree(created_by), btree(updated_by), btree(archived_by).

**Important contract:** `user_accounts.id` and `members.id` are different identity domains. The account-to-member relation is explicit and one-to-one in the current schema. A human actor is resolved through the account, not by treating a Member UUID as an actor ID.

### 3.3 `trhub.system_roles`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| role_key | text | No | — | UNIQUE |
| role_name | text | No | — | |
| description | text | Yes | — | |
| is_system_role | boolean | No | false | |
| is_active | boolean | No | true | |
| created_at | timestamptz | No | now() | |
| created_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| updated_at | timestamptz | No | now() | |
| updated_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |

Indexes: PK(id), UNIQUE(role_key), btree(created_by), btree(updated_by).

### 3.4 `trhub.permissions`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| permission_key | text | No | — | UNIQUE |
| module_key | text | No | — | |
| description | text | No | — | |
| is_sensitive | boolean | No | false | Metadata only; not column-level enforcement |
| is_active | boolean | No | true | |
| created_at | timestamptz | No | now() | |

Indexes: PK(id), UNIQUE(permission_key).

### 3.5 `trhub.user_roles`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| user_id | uuid | No | — | FK user_accounts(id), RESTRICT |
| role_id | uuid | No | — | FK system_roles(id), RESTRICT |
| assigned_at | timestamptz | No | now() | |
| assigned_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| revoked_at | timestamptz | Yes | — | |
| revoked_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| revocation_reason | text | Yes | — | Required/nonblank when revoked |

Indexes: PK(id), partial UNIQUE(user_id, role_id) WHERE revoked_at IS NULL, btree(role_id), btree(assigned_by), btree(revoked_by).

### 3.6 `trhub.role_permissions`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| role_id | uuid | No | — | FK system_roles(id), RESTRICT |
| permission_id | uuid | No | — | FK permissions(id), RESTRICT |
| granted_at | timestamptz | No | now() | |
| granted_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |

Indexes: PK(id), UNIQUE(role_id, permission_id), btree(permission_id), btree(granted_by).

### 3.7 `trhub.user_permissions`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| user_id | uuid | No | — | FK user_accounts(id), RESTRICT |
| permission_id | uuid | No | — | FK permissions(id), RESTRICT |
| granted_at | timestamptz | No | now() | |
| granted_by | uuid | No | — | FK user_accounts(id), RESTRICT |
| revoked_at | timestamptz | Yes | — | |
| revoked_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| revocation_reason | text | Yes | — | Required/nonblank when revoked |

Indexes: PK(id), partial UNIQUE(user_id, permission_id) WHERE revoked_at IS NULL, btree(permission_id), btree(granted_by), btree(revoked_by).

**Known gap:** Current table has no expiry, resource scope, or explicit delegation-ceiling columns. Do not enable time-limited or scoped direct grants until the approved physical model and enforcement are designed and tested.

### 3.8 `trhub.organizational_positions`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| position_key | text | No | — | UNIQUE |
| title | text | No | — | |
| description | text | Yes | — | |
| is_active | boolean | No | true | |
| created_at | timestamptz | No | now() | |
| created_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| updated_at | timestamptz | No | now() | |
| updated_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |

Indexes: PK(id), UNIQUE(position_key), btree(created_by), btree(updated_by).

### 3.9 `trhub.member_positions`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| member_id | uuid | No | — | FK members(id), RESTRICT |
| position_id | uuid | No | — | FK organizational_positions(id), RESTRICT |
| start_date | date | No | — | |
| end_date | date | Yes | — | CHECK NULL or end_date >= start_date |
| assigned_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| assignment_note | text | Yes | — | |
| created_at | timestamptz | No | now() | |

Indexes: PK(id), btree(member_id), btree(position_id), btree(assigned_by), GiST exclusion index over member_id + position_id + date range. The exclusion constraint prevents overlapping duplicate assignments of the same position to the same member while allowing distinct positions to overlap.

### 3.10 `trhub.password_reset_log`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| user_id | uuid | No | — | FK user_accounts(id), RESTRICT |
| performed_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| reset_method | text | No | — | CHECK: Admin_Reset, Self_Service, Recovery_Flow |
| outcome | text | No | — | CHECK: Requested, Completed, Failed, Expired |
| occurred_at | timestamptz | No | now() | |
| technical_reference | text | Yes | — | Must not contain credentials/secrets |

Indexes: PK(id), btree(user_id, occurred_at DESC), btree(performed_by).

### 3.11 `trhub.audit_log`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | bigint GENERATED ALWAYS AS IDENTITY | No | identity | PK |
| actor_user_id | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| action | text | No | — | |
| module_key | text | No | — | |
| entity_type | text | No | — | |
| entity_id | text | Yes | — | Current IAM audit representation is textual |
| old_values | jsonb | Yes | — | Must be allowlisted/redacted |
| new_values | jsonb | Yes | — | Must be allowlisted/redacted |
| occurred_at | timestamptz | No | now() | |
| request_id | text | Yes | — | |
| ip_fingerprint | text | Yes | — | Fingerprint, not raw IP |
| user_agent_summary | text | Yes | — | Summary only |
| outcome | text | No | 'Success' | CHECK: Success, Denied, Failed |

Indexes: PK(id), btree(actor_user_id, occurred_at DESC), btree(entity_type, entity_id), btree(occurred_at DESC).

### 3.12 `trhub.user_sessions`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | uuid | No | gen_random_uuid() | PK |
| user_id | uuid | No | — | FK user_accounts(id), RESTRICT |
| provider_session_ref | text | Yes | — | UNIQUE |
| created_at | timestamptz | No | now() | |
| last_seen_at | timestamptz | Yes | — | |
| expires_at | timestamptz | No | — | CHECK expires_at > created_at |
| revoked_at | timestamptz | Yes | — | |
| revoked_by | uuid | Yes | — | FK user_accounts(id), RESTRICT |
| device_summary | text | Yes | — | |
| ip_fingerprint | text | Yes | — | Fingerprint, not raw IP |

Indexes: PK(id), UNIQUE(provider_session_ref), btree(user_id, expires_at DESC), btree(revoked_by).

### 3.13 `trhub.login_attempts`
| Column | Type | Null | Default | Notes |
|---|---|---:|---|---|
| id | bigint GENERATED ALWAYS AS IDENTITY | No | identity | PK |
| username_normalized | text | No | — | |
| attempted_at | timestamptz | No | now() | |
| outcome | text | No | — | CHECK: Success, Failure, Throttled, Blocked |
| failure_reason_code | text | Yes | — | Controlled code; no secret |
| ip_fingerprint | text | Yes | — | Fingerprint, not raw IP |
| user_agent_summary | text | Yes | — | Summary only |

Indexes: PK(id), btree(attempted_at DESC), btree(username_normalized, attempted_at DESC).

## 4. Foreign-key map
All listed FKs use `ON DELETE RESTRICT`:
- `user_accounts.member_id -> members.id`.
- `user_roles.user_id -> user_accounts.id`; `user_roles.role_id -> system_roles.id`; assigned/revoked actors -> `user_accounts.id`.
- `role_permissions.role_id -> system_roles.id`; `role_permissions.permission_id -> permissions.id`; grantor -> `user_accounts.id`.
- `user_permissions.user_id -> user_accounts.id`; permission -> `permissions.id`; grantor/revoker -> `user_accounts.id`.
- `member_positions.member_id -> members.id`; position -> `organizational_positions.id`; assigner -> `user_accounts.id`.
- `password_reset_log.user_id/performed_by -> user_accounts.id`.
- `audit_log.actor_user_id -> user_accounts.id`.
- `user_sessions.user_id/revoked_by -> user_accounts.id`.
- `members`, `user_accounts`, `system_roles`, and `organizational_positions` created/updated/archive actor references -> `user_accounts.id` where those columns exist.

## 5. Security and physical-design findings
1. RLS is enabled on all 13 tables, but no policies or direct client grants exist. This is intentionally fail-closed, not evidence of a usable client authorization layer.
2. The current `audit_log.entity_type + entity_id` is a legacy textual reference, not a typed FK. Do not use it as a precedent for new EPM history/version tables; the approved EPM design requires typed FKs.
3. `permissions.is_sensitive` is metadata only. It does not hide columns or implement field-level authorization.
4. `user_roles` and `user_permissions` have revocation metadata but no expiry/scope/delegation-ceiling columns.
5. `user_accounts` currently enforces one account per Member. This matches the approved one-account-per-member requirement; confirm any Super Admin account/member exception against the approved identity provisioning contract before implementation.
6. The live schema contains legacy seeded permission vocabulary (six permission keys) and role grants that differ from Permission Catalog v1.0. Do not alter seeds until the replacement authorization migration and tests are ready.
7. Password authentication design must not expose synthetic emails or credential material. This dictionary does not specify a custom password store or authorize changing Supabase Auth architecture.

## 6. Explicit unresolved items
- Exact source SQL for migrations 0002–0010 remains missing from the repository. Recover original applied migration files before creating the next migration; never reconstruct them from live schema.
- Confirm actor/Member account exception and Super Admin provisioning against the original approved IAM logical model.
- Resolve expiry and delegation-ceiling physical model before enabling direct grants with those semantics.
- Complete table-by-table RLS and safe projection contracts, then executable positive/negative tests.
- Reconcile exact column/constraint provenance with the original IAM logical design and original migration source files.

## 7. Acceptance and execution boundary
- This is a read-only physical dictionary based on live catalog inspection, not a migration proposal ready for execution.
- No DDL was generated or applied.
- No RLS policies, grants, helper functions, Auth settings, users, or data were changed.
- Catalog inspection is not a substitute for CI or application tests.
