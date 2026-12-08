# IAM Permission Matrix — reviewed baseline v0.3

## Status
**Reviewed against live seed data on 2026-12-08.** This is a proposed authorization contract, not a deployed grant list. No live permissions, RLS policies, database grants, accounts, Auth settings, or functions were changed.

Technical roles are separate from organizational positions. Holding Chair, Vice Chair, Governorate Coordinator, or another organizational position does not automatically assign a technical role.

## Role intent
| Technical role | Intended scope | Explicit exclusions |
|---|---|---|
| Super Admin | Full system ownership, security administration, IAM, global settings, audit, restricted export | None within approved system boundary; all actions audited |
| System Admin | Day-to-day system administration within explicitly granted permissions | No audit-log access, implicit Super Admin authority, unrestricted security/session controls, or export |
| Deputy Admin | Full operational authority across modules 2–9, including create, view, update, publish, approve, and archive for operational records within committee scope | No IAM/account lifecycle, credentials, role/permission administration, session revocation, global settings, audit, or export; sensitive fields remain restricted |
| Member | Own, assigned, participating, or explicitly shared records | No committee-wide read; no administrative or export access |

## Proposed capability matrix
Legend: **Full** = permitted subject to audit; **Scoped** = only within assigned permissions and record scope; **No** = denied by default.

| Capability | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| Global system settings | Full | No by default; narrowly delegated non-security settings only | No | No |
| Create/update member profiles | Full | Scoped administrative access | No by default | Member may update own approved contact fields only; other profile changes require an authorized administrator |
| View member directory | Full | Scoped | No by default; operational minimum only if approved | Own profile only |
| Create/disable/archive accounts | Full | Granular delegated account operations only | No | No |
| Reset passwords / issue temporary credentials | Full | Explicit per-operation delegation only | No | No |
| Assign/revoke technical roles and permissions | Full | No by default; never Super Admin or privilege elevation | No | No |
| Revoke another user's sessions | Full | No by default | No | No |
| Operate Planning & Projects (module 2) | Full | Scoped | Full operational CRUD/publish/approve/archive | Own/assigned/participating/shared |
| Operate Training Management (module 3) | Full | Scoped | Full operational CRUD/publish/approve/archive | Own/assigned/participating/shared |
| Operate Evaluation & Performance (module 4) | Full | Scoped | Full operational CRUD/publish/approve/archive; sensitive-field limits | Own results / assigned tasks only |
| Operate Meetings & Approvals (module 5) | Full | Scoped | Full operational CRUD/publish/approve/archive | Invited/assigned items only |
| Operate Documents (module 6) | Full | Scoped | Full operational CRUD/publish/approve/archive; restricted/private documents remain excluded unless explicitly authorized | Explicitly shared documents only |
| Operate Communication (module 7) | Full | Scoped | Full operational management and publishing within committee scope | Relevant channels/notifications only |
| Operate Surveys (module 8) | Full | Scoped | Full operational CRUD/publish/approve/archive; respondent identity remains restricted | Published public survey submission; internal survey only if invited |
| View reports/dashboard | Full | Scoped | Operational dashboards within modules 2–9 | Personal/assigned summaries only |
| Export committee data | Full, audited | No by default | No | No |
| View audit log | Full | No | No | No |

Deputy Admin receives full operational authority across modules 2–9, including create, view, update, publish, approve, and archive within the committee's operational scope. This does not grant IAM/security authority, data export, or unrestricted access to sensitive fields, private survey identities, private evaluation responses, or restricted documents. Record and field protections remain mandatory.

## System Admin delegation boundary (approved design)
- System Admin handles day-to-day technical administration only through explicit, granular permissions assigned by Super Admin.
- Permitted delegation may include member-profile administration and selected account lifecycle operations (view/create/disable/reset password) only where each operation is separately granted.
- System Admin cannot create, assign, or modify Super Admin authority; cannot grant permissions beyond its own explicit delegation ceiling; cannot change technical roles/permissions by default.
- System Admin has no audit-log access, data export, session revocation, or security-sensitive/global security settings.
- Any narrowly delegated non-security setting must be explicit, revocable, and audited. No implied authority from the System Admin role itself.

## Permission granularity required
Do not implement coarse permissions such as iam.accounts.manage as a single switch. Define separate keys at minimum:
- iam.members.view, iam.members.create, iam.members.update, iam.members.archive
- iam.accounts.view, iam.accounts.create, iam.accounts.disable, iam.accounts.reset_password
- iam.roles.view, iam.roles.assign, iam.roles.manage
- iam.sessions.revoke
- audit.view
- For each operational module: .view, .create, .update, .publish, .approve, .archive
- reports.view, reports.export

Only introduce permissions for operations that exist in the product. Publish, approve, archive, and export must not be implied by update or view.

## Live seed audit — observed, not desired
The current live seed contains four active roles and six active permissions. Observed assignments:

| Role | Current seeded permissions |
|---|---|
| Super Admin | system.settings.manage, iam.roles.manage, iam.members.manage, iam.members.view, audit.view, iam.accounts.manage |
| System Admin | iam.members.manage, iam.members.view, audit.view, iam.accounts.manage |
| Deputy Admin | iam.members.view, audit.view |
| Member | None |

### Findings requiring reconciliation
1. **Critical — Deputy Admin has audit.view.** This conflicts with the approved exclusion of audit access. Remove from the future intended grant set; do not change the live seed until replacement authorization and tests are ready.
2. **High — System Admin has audit.view.** Current seed grants it, while the reviewed baseline says no by default and only a narrowly approved grant if required. Decide whether there is an operational need.
3. **High — iam.accounts.manage is too broad.** Split account viewing, creation, disabling, password reset, and session revocation. Never let this key silently include session revocation.
4. **High — iam.members.manage is too broad.** Split create, update, archive, and sensitive-field access.
5. **High — Deputy Admin's current iam.members.view is narrower than approved operational scope.** Module-level permissions for modules 2–9 have not been seeded; record and field scopes still need definition.
6. **Medium — Member currently has no direct seeded permissions.** Model self/assignment/participation/share-scoped access explicitly, not committee-wide access.
7. **Medium — user_permissions exists.** Direct user grants must be constrained, audited, and must not exceed the grantor's delegation ceiling; define expiry and revocation behavior.
8. **Medium — permissions.is_sensitive exists.** Sensitive fields and operations need explicit server-side handling; the boolean flag alone is not an authorization policy.

## Record-scope rules
A user may access an operational record only when a verified relationship exists: owner, assignee, participant/attendee/trainee, or explicit share. Never accept a client-supplied member ID, owner ID, assignment, role, or permission as proof of access. Every update must verify both existing-row scope and resulting-row scope.

## Member self-service profile boundary
- Members may view their own profile and update only explicitly approved contact fields (for example, their own phone/contact number fields where present).
- Members cannot change their member ID/code, official membership reference, join date, organizational positions, membership/account status, technical roles, permissions, or another member's data.
- Changes to legal/official identity fields such as full name are handled through an authorized administrator and should be audited; do not treat self-service contact editing as permission to rewrite the official member record.
- The UI must expose only the editable fields; the server must enforce an allowlist and reject protected-field changes even if a client submits them manually.

## Sensitive data boundaries
- Member phone numbers and private notes: smallest administrative scope; ordinary operators receive only required fields.
- Evaluation answers and individual performance notes: assigned evaluators and explicitly authorized review roles only.
- Survey respondent identity: separate anonymous/public submission from identifiable internal responses; identity is not exposed to ordinary operators by default.
- Private documents and meeting notes: explicit sharing/assignment required.
- Audit log: Super Admin only. System Admin, Deputy Admin, and Member are denied.

## Implementation gates
1. Approve exact capability keys and role grants.
2. Define ownership, assignment, participant, and sharing relations per module.
3. Define System Admin delegation ceiling and direct-user-grant rules.
4. Write positive and negative authorization tests for every operation and record scope.
5. Implement trusted server-side authorization helpers.
6. Only then add RLS policies and minimum required database grants.
7. Verify with Supabase security advisors and integration tests before enabling client access.

## Security implementation notes
- RLS is row filtering, not a replacement for application authorization or field-level controls.
- Never use user-editable Auth metadata for authorization decisions.
- UPDATE policies need both USING and WITH CHECK; test required SELECT policy behavior.
- Views must not accidentally bypass RLS; use security-invoker views where supported or keep them inaccessible to client roles.
- Never expose service-role credentials to the browser.

## Granular permission catalog
The approved key vocabulary and module action pattern are defined in [PERMISSION-CATALOG-v1.0.md](./PERMISSION-CATALOG-v1.0.md). The catalog is a design baseline only; it is not seeded into the live database. Exact table-to-module mapping and row/field policies remain implementation gates.
