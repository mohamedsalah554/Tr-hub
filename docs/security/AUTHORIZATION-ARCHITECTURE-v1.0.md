# Authorization Architecture v1.0

## Status and scope
Design baseline for the IAM authorization layer. This document does not deploy code or change the live database. It describes the authorization flow and safe implementation gates using the current IAM schema and the approved Permission Catalog v1.0.

Live schema inspection on 2026-12-08 confirmed 13 tables in `trhub`; all 13 have RLS enabled, and no RLS policies or Data API grants are configured for the client roles. The operational module tables for modules 2–8 do not yet exist in the live schema. No authorization helper functions have been deployed.

## Security invariants
1. Deny by default. Missing, inactive, unknown, or ambiguous authorization data means deny.
2. Authentication is not authorization. A valid Supabase Auth JWT alone grants no application permission.
3. The server derives the actor from `auth.uid()`; never trust client-supplied user IDs, member IDs, role keys, permission keys, owner IDs, or relationship claims.
4. Technical roles are independent of organizational positions.
5. A permission key authorizes one action only. It does not grant row scope, sensitive fields, workflow transitions, export, or another action.
6. All protected data operations must be enforced server-side and by database RLS where the client can reach the database.
7. Service-role credentials remain server-only and are never used as a shortcut around application authorization.
8. All sensitive mutations and privileged decisions are audited without credentials, tokens, passwords, or synthetic Auth emails.

## Trusted actor resolution
For a request using Supabase Auth:
1. Read the authenticated subject only from the verified request context (`auth.uid()` in Postgres or the verified Auth user in an Edge Function).
2. Resolve exactly one active `trhub.user_accounts` row where `auth_subject` matches the verified subject.
3. Require `account_status` to be an explicitly allowed active state, `archived_at IS NULL`, and any required session checks to pass.
4. Resolve the linked `member_id` from that row. The member link is server-derived.
5. Reject missing, duplicate, disabled, locked, pending-first-login, or archived accounts for ordinary protected operations. Password-change-only flows are a separate narrowly scoped exception.

Do not resolve identity from username, display name, request body, URL parameters, user-editable Auth metadata, or a synthetic email supplied by the browser.

## Effective permission calculation
A permission is effective only if all conditions hold:
- Actor identity resolves to one active internal account.
- The permission definition exists and `permissions.is_active = true`.
- At least one active assigned technical role grants the permission through `user_roles` + `role_permissions`, OR an active direct user grant exists through `user_permissions`.
- The grant has not been revoked.
- For direct grants, the grantor was authorized to delegate that exact permission and the grant did not exceed the grantor's delegation ceiling.
- The role/user grant is not expired. Current `user_permissions` and `user_roles` tables do not have expiry columns; expiry support is a required physical-design change before time-limited delegation is enabled.
- No explicit deny/suspension rule applies. The current schema has no deny-grant model; do not imply one exists.

Role grants are additive in the proposed v1 model. A direct grant must not be treated as a way to elevate System Admin beyond its ceiling or bypass a role boundary. The Super Admin role is not assignable by System Admin or Deputy Admin. Only the authorized Super Admin control path may assign/revoke privileged technical roles.

## Authorization decision pipeline
Evaluate in this order; fail closed at the first failed check:

1. **Identity:** authenticated subject maps to exactly one internal account.
2. **Lifecycle:** account and member state permit the requested operation.
3. **Permission:** exact key for the requested action is effective.
4. **Role/delegation boundary:** actor's role and delegation ceiling permit the action; no protected-role escalation.
5. **Record scope:** requested row is in the committee boundary and the actor has a verified relationship to it, or an explicitly authorized administrative scope.
6. **Field scope:** selected/returned/updated columns are allowed; sensitive fields require a separate sensitive permission.
7. **Workflow:** state transition is valid; publish/approve/archive are separate actions.
8. **Audit:** record privileged mutation and required security events without secrets.

The frontend may hide unavailable controls for usability, but UI checks never replace any step above.

## Record scope model
- **Super Admin:** global system scope within the approved application boundary.
- **System Admin:** no blanket access. Only the exact technical/admin resources and records covered by explicit delegated permissions.
- **Deputy Admin:** committee operational scope for modules 2–8. Sensitive fields, restricted documents, private evaluation answers, respondent identities, IAM, audit, and export remain separately protected.
- **Member:** own profile; own/assigned/participating records; attendee/trainee/evaluator records where the data model proves that relationship; explicitly shared documents or records. No committee-wide read.
- **Public visitor:** only published public surveys and their public fields through a dedicated public-safe endpoint/view. No direct access to internal tables or respondent identity.

The database must prove scope using stored foreign-key relationships. Never accept a request-body assertion such as `member_id = me`, `owner_id = me`, or `is_assigned = true` as evidence.

## Field-level protection
Ordinary table-level SELECT is not sufficient where a row contains both public-to-role and restricted columns. Use one of:
- a narrow safe view with an explicit column list and `security_invoker = true` where supported; or
- a server-side endpoint that selects an explicit allowlist of columns after authorization.

Do not expose `SELECT *` for member, evaluation, survey response, account, session, or audit records. Self-service profile updates must use a strict allowlist: current member may update approved contact fields only (currently identified candidates: `phone_primary`, `phone_secondary`); member code, full name, membership reference, join date, status, notes, positions, account fields, roles, and permissions remain protected. Server must reject extra protected fields, not silently trust UI omissions.

## Helper-function architecture
Proposed helpers belong in a non-exposed schema (for example, `private`), not in the API-exposed `trhub` schema:
- `private.current_account_id()` — resolve one active account from verified `auth.uid()`.
- `private.current_member_id()` — return the linked member ID for the resolved actor.
- `private.has_permission(permission_key text)` — evaluate the exact active permission.
- `private.can_access_record(module_key text, record_id uuid, action_key text)` — enforce module relationship scope after the module schema exists.
- `private.can_access_sensitive(permission_key text)` — separate sensitive-field/record authorization.
- `private.can_transition(module_key text, record_id uuid, transition_key text)` — enforce workflow state and assigned approval authority when workflow tables exist.

Implementation requirements:
- Prefer SECURITY INVOKER when it can safely read the required data without recursive RLS.
- If a SECURITY DEFINER helper is necessary to read internal authorization tables under RLS, it must be narrowly scoped, owned by a trusted non-login database role, use a fixed safe `search_path`, fully qualify object names, validate `auth.uid()` internally, avoid dynamic SQL, and expose only boolean/UUID decisions rather than raw authorization rows.
- Revoke default EXECUTE from PUBLIC/anon. Grant only the minimum EXECUTE needed to authenticated (and only safe public-survey helpers to anon if later required).
- Keep helper schema out of exposed API schemas. Never grant client roles direct read access to role/grant tables merely to make helpers work.
- Add tests proving helpers cannot be used to impersonate another actor, enumerate accounts, or bypass record/field checks.
- Do not add helper functions until the required behavior has executable tests and a reviewed migration.

## RLS policy pattern
For each table, document the table's module, sensitivity, supported actions, and row-scope relationship before creating a policy.
- SELECT: exact view permission AND record-scope predicate.
- INSERT: exact create permission AND WITH CHECK validates server-derived actor/committee/relationship values.
- UPDATE: exact update permission AND USING validates the existing row AND WITH CHECK validates the resulting row. Protect immutable identity, ownership, committee, and relationship columns unless a separate workflow explicitly permits changes.
- DELETE: deny by default. Prefer archive/status transitions; no hard-delete permission is in the catalog.
- Sensitive columns: never assume RLS hides individual columns. Use safe views or trusted server endpoints.
- Cross-table policies must be reviewed for recursion, side channels, and unauthorized relationship discovery.

The current IAM tables already have RLS enabled but no policies. Do not enable client grants or add broad policies as part of this design increment.

## Direct grants and delegation
The current `user_permissions` table records grantor and revocation metadata but has no expiry, scope, or delegation-ceiling columns. Before enabling direct grants:
- add explicit expiry and optional resource/record scope only if supported by the approved product model;
- validate grantor authority for the exact permission;
- prohibit System Admin and Deputy Admin from granting any protected IAM, audit, export, security, or Super Admin capability;
- record grant/revoke events in audit log;
- define what happens when the grantor loses the permission used to delegate;
- ensure revocation is effective on the next protected request.

No direct-user grant should be considered production-ready until these controls are implemented and tested.

## Session and authorization freshness
Account disablement, role revocation, permission revocation, and session revocation must block protected requests according to a documented freshness contract.
- Do not assume deleting `trhub.user_sessions` invalidates a Supabase Auth JWT.
- The current schema has `provider_session_ref`, `expires_at`, and `revoked_at`, but the exact binding between a verified JWT and an internal session row is not yet established.
- Before rollout, choose and test one trusted mapping: a server-issued application session identifier/claim verified against the active session row, or a bounded short-lived JWT strategy combined with Auth revocation and server-side account/permission checks.
- Do not claim immediate revocation until a protected-request test proves it.
- Any refresh flow must re-check account status and effective permissions.

## Authorization test layers
1. Pure unit tests for permission resolution, additive grants, revocations, delegation ceilings, and role boundaries.
2. SQL helper tests under simulated authenticated subjects, including missing/duplicate account mapping and inactive accounts.
3. RLS integration tests as anon and authenticated for each operation, including negative cross-member and cross-record attempts.
4. Field tests that attempt to read/update protected columns through direct API requests.
5. Workflow tests for invalid publish/approve/archive transitions.
6. Revocation tests that retry a protected request after role, permission, account, and session revocation.
7. Privilege tests proving client roles cannot read internal role/grant/audit/session tables or invoke helpers to bypass policy.

Acceptance cases IAM-001–IAM-094 are the specification baseline; executable tests must reference the relevant IDs.

## Live-state observations and non-changes
- Live schema `trhub` has 13 IAM tables; all have RLS enabled and `relforcerowsecurity = false`.
- No policies or Data API grants have been introduced by this increment.
- Live seed still contains legacy coarse permission keys and legacy audit grants to System Admin and Deputy Admin. These are known discrepancies against the approved target design; do not treat the live seed as compliant.
- Operational tables for modules 2–8 are not yet present in the live schema.
- No helper functions, Edge Functions, new Auth users, or live permission changes were made.

## Account lifecycle access policy (approved)
The approved account-status behavior is:
- `active`: may access protected application features according to effective permissions, record scope, field scope, and workflow rules.
- `pending`: may access only the first-login password-change flow. No ordinary module/API access, profile access, or data reads are allowed.
- `locked`: temporarily blocked from authentication/application access until an authorized administrative unlock process completes.
- `disabled`: blocked from application access; existing sessions must fail protected-request checks.
- `archived`: permanently unavailable for ordinary sign-in and protected application access; preserve records for audit/history.

The server and database must enforce these states on every protected request, not only in the frontend. Password-change-only access for `pending` must be a dedicated narrowly scoped server flow that cannot be used to call ordinary APIs. State transitions must be audited. Account status is server-managed; users cannot change their own status.

## Super Admin cardinality policy (approved)
- Exactly one Super Admin account is permitted for the system.
- No administrator, including System Admin or Deputy Admin, may create, promote, or assign a second Super Admin.
- The Super Admin role cannot be granted through ordinary role assignment, direct permission grants, or self-service flows.
- Recovery of the sole Super Admin account must use a separately designed, documented break-glass recovery procedure with strong identity verification, dual control where feasible, complete audit evidence, and post-recovery review. The procedure must restore access to the existing Super Admin identity; it must not silently create a second standing Super Admin.
- Until that recovery procedure is implemented and tested, no in-app Super Admin replacement or elevation flow is permitted.

## Direct permission grant policy (approved for v1)
- V1 uses role-based permissions plus narrowly scoped administrative delegation only.
- Direct user-to-permission grants are not supported in v1. The `user_permissions` table must not be used to grant effective permissions to an account in v1; retain it only if needed for a future migration path, clearly marked inactive/deprecated, or remove it in the later approved schema cleanup.
- A user's effective permissions are derived from their active technical roles and the explicit delegation ceiling assigned to the delegating administrator. Delegation does not allow creating or assigning Super Admin authority, bypassing role boundaries, or exceeding the delegator's own authority.
- Any future introduction of direct grants requires a separately approved design covering expiry, scope, grantor authority, revocation, audit, conflict resolution, and tests before implementation.

## Session revocation freshness policy (approved)
- A session/account/permission revocation must take effect for protected operations within 60 seconds at the latest.
- Every protected request must validate the authenticated identity, current account lifecycle state, and effective authorization against server-side authoritative state. Do not rely solely on JWT role/permission claims or client-side state.
- The application must use a trusted server-side request gateway (for example, Edge Functions) for protected operations. Direct client access to protected tables through the Supabase Data API remains disabled unless an independently verified design can enforce the same freshness guarantee.
- If authorization/session validation is cached, the maximum cache lifetime is 60 seconds; revocation events should invalidate caches sooner. Sensitive operations must use a fresh server-side check and must not rely on a stale authorization cache.
- The JWT-to-session binding must be verified using the provider-issued session identifier (not user metadata) and mapped to the active `trhub.user_sessions` record. The exact claim and provider mapping must be confirmed against current Supabase Auth behavior before implementation; do not assume `provider_session_ref` is already correctly populated.
- Revocation must update the server-side session state and be checked on every protected request. Token expiry or client sign-out alone is not sufficient evidence of immediate revocation.
- Acceptance criterion: after revocation, no protected request may succeed later than 60 seconds after the authoritative revocation timestamp. If a request is in flight at the revocation instant, it must not begin a new protected operation after its authorization check expires.

## Decisions still required before implementation
1. Map the future module tables and relationship keys from the approved detailed database design before writing record-scope helpers and RLS policies.
2. Confirm whether Super Admin is a single reserved account or a role that may have more than one holder under an explicit recovery procedure.
3. Confirm whether direct user grants are needed in v1 or whether all permissions should be role-based plus narrowly delegated admin operations.
4. Finalize the session-to-JWT binding and revocation freshness target.
5. Map the future module tables and relationship keys from the approved detailed database design before writing record-scope helpers and RLS policies.

## Planning & Projects — published plan visibility (approved)
- All authenticated committee members may read published plans and their published objectives across the committee, regardless of project/team/task membership.
- Draft, in-review, archived, or otherwise unpublished plans/objectives are not visible to ordinary Members.
- This read access does not grant update, create, publish, approve, archive, or delete authority.
- KPI targets/definitions may be exposed only as part of the published plan/objective view where explicitly approved; internal KPI measurements and measurement history are not included in this member-wide visibility rule.
- Project, team, task, assignment, update, milestone, deliverable, and other operational records retain their own record-scope rules; visibility of a published plan/objective does not grant access to linked project/task records.
- Deputy Admin retains committee-wide operational access subject to sensitive-field and workflow restrictions. System Admin requires explicit delegation for each action. Super Admin remains the sole global administrator.
- Enforce publication state and member read scope server-side; do not rely on frontend filtering.

## Planning & Projects — project team member visibility (approved)
- An active member of a project's team may read the full non-sensitive project workspace for the duration of their active membership: project profile/description/status/dates, linked objectives, milestones, project progress updates, and deliverables metadata/content where the linked document's own confidentiality and access rules permit.
- Team membership does not grant project administration or mutation rights by itself. Member changes are limited to separately assigned responsibilities and explicit task-assignment permissions.
- A team member does not automatically gain access to other members' task assignments, private task updates, sensitive evaluation information, restricted documents, or other confidential records.
- Project team membership is time-bounded. Access is denied before the membership start and after its end/revocation, except for any separately approved historical/self records.
- A published plan's visibility and project membership are independent grants: reading a published plan does not grant project access; project membership grants the project workspace visibility described above, not unrestricted access to the linked plan's drafts or internal KPI measurements.
- Enforce membership status and dates server-side on each request; document confidentiality remains an independent gate.

## Planning & Projects — task assignee permissions (approved)
- A Member assigned to a task may read the task details and its linked project context, subject to the project's own access rules.
- The assignee may update only their own task-assignment status, add execution updates/progress, submit task deliverables, and record a delay reason or extension request.
- The assignee cannot reassign the task, edit another member's assignment, change the authoritative due date, delete the task, or finally close/approve the task unless a separate explicit permission/workflow grants that action.
- Assignment-level updates and status history must be attributed to the authenticated actor and retained as audit/history records; no client-supplied actor identity is trusted.
- Project team membership alone does not expose other members' assignments or private updates. Task assignment grants only the assignee's own assignment scope plus permitted task/project context.
- Enforce task state transitions and assignment ownership server-side; frontend controls are not authorization boundaries.
