# Permission Catalog v1.0

## Status
Approved design baseline for granular permission keys. This catalog defines the authorization vocabulary; it is not a live grant list and has not been seeded into Supabase. No RLS policy, database grant, account, Auth setting, or live permission assignment was changed.

## Naming convention
`<domain>.<resource>.<action>`. Keys are immutable API/database contracts once implemented. A permission grants an operation only; it never bypasses record scope, field restrictions, account status, or workflow state.

## Global and identity/access permissions

| Permission key | Description | Sensitive |
|---|---|---:|
| system.settings.view | View non-secret system configuration | Yes |
| system.settings.update | Update explicitly manageable non-security settings | Yes |
| iam.members.view | View member records within granted administrative scope | No |
| iam.members.create | Create member records | No |
| iam.members.update | Update member records within field allowlist | No |
| iam.members.archive | Archive member records; never hard-delete | Yes |
| iam.members.sensitive.view | View restricted member fields | Yes |
| iam.profile.self.view | View own member profile | No |
| iam.profile.self.contact.update | Update own allowlisted contact fields only | No |
| iam.accounts.view | View account metadata; never credentials/secrets | Yes |
| iam.accounts.create | Create an account through the trusted account-provisioning flow | Yes |
| iam.accounts.disable | Disable an account | Yes |
| iam.accounts.password.reset | Issue/reset a password through trusted server-side flow | Yes |
| iam.roles.view | View technical roles and permission definitions | Yes |
| iam.roles.assign | Assign/revoke technical roles within explicit delegation ceiling | Yes |
| iam.roles.manage | Create/update/deactivate role and permission definitions | Yes |
| iam.sessions.revoke | Revoke another user's sessions through the trusted Auth/session flow | Yes |
| audit.view | View audit log; Super Admin only | Yes |
| reports.view | View permitted committee reports and dashboards | No |
| reports.export | Export committee data; Super Admin only | Yes |

## Operational module permission pattern

For each module below, define the following distinct keys. Do not infer one action from another.

- `<module>.view` — read records after record/field scope checks.
- `<module>.create` — create records with server-derived ownership and validated relations.
- `<module>.update` — update allowed fields while validating both old and resulting record scope.
- `<module>.publish` — publish eligible content only after required validation/workflow checks.
- `<module>.approve` — perform the approval step assigned to the actor; not a substitute for governance decisions reserved outside the workflow.
- `<module>.archive` — archive records; no hard delete.

| Module | module key | Permission keys |
|---|---|---|
| 2. Planning & Projects | planning | planning.view, planning.create, planning.update, planning.publish, planning.approve, planning.archive |
| 3. Training Management | training | training.view, training.create, training.update, training.publish, training.approve, training.archive |
| 4. Evaluation & Performance | evaluation | evaluation.view, evaluation.create, evaluation.update, evaluation.publish, evaluation.approve, evaluation.archive |
| 5. Meetings & Approvals | meetings | meetings.view, meetings.create, meetings.update, meetings.publish, meetings.approve, meetings.archive |
| 6. Documents Management | documents | documents.view, documents.create, documents.update, documents.publish, documents.approve, documents.archive |
| 7. Communication & Notifications | communication | communication.view, communication.create, communication.update, communication.publish, communication.approve, communication.archive |
| 8. Surveys Management | surveys | surveys.view, surveys.create, surveys.update, surveys.publish, surveys.approve, surveys.archive |

Module-specific sensitive access remains separate from these operational keys:
- `evaluation.responses.sensitive.view` — private evaluator answers/notes.
- `surveys.respondents.identity.view` — identifiable respondent data.
- `documents.restricted.view` — restricted/private documents.
- `members.sensitive.view` — sensitive member fields (alias for IAM implementation only if consolidated; do not duplicate catalog keys in seed).

## Role grant baseline

| Role | Default grant strategy |
|---|---|
| Super Admin | Full catalog, including sensitive capabilities and export; all privileged actions audited |
| System Admin | No blanket operational grants. Super Admin delegates exact technical/admin keys per operation; never audit, export, Super Admin elevation, or session revocation |
| Deputy Admin | Full operational keys for modules planning, training, evaluation, meetings, documents, communication, surveys within committee scope; no IAM lifecycle, security administration, audit, export, or sensitive-data keys by implication |
| Member | Own profile view/contact update; operational view only for owned, assigned, participating, or explicitly shared records; no committee-wide scope |

## Mandatory authorization dimensions (not permission keys)
1. **Record scope:** committee boundary plus verified owner, assignee, participant, attendee, trainee, evaluator assignment, or explicit share relationship as appropriate to the module.
2. **Field scope:** return/update only allowlisted fields; sensitive fields require a separate sensitive permission.
3. **Workflow scope:** publish/approve only when record state and required preceding steps permit it.
4. **Delegation ceiling:** System Admin and direct user grants cannot exceed the grantor's active permissions and delegation ceiling.
5. **Freshness:** revocations and account disablement must be enforced on the next protected request according to the server-side session/authorization freshness contract.
6. **Audit:** log privileged changes and security-sensitive denials/successes without passwords, tokens, or secrets.

## Implementation constraints
- Do not use broad compatibility grants such as `iam.accounts.manage`, `iam.members.manage`, or `<module>.manage`.
- Never treat role names, organizational positions, frontend visibility, user-editable Auth metadata, or client-supplied IDs as proof of authorization.
- Keep authorization helpers in a non-exposed/internal schema where possible. Prefer SECURITY INVOKER. If a SECURITY DEFINER function is unavoidable, keep it non-exposed, restrict EXECUTE explicitly, validate the authenticated actor and all inputs, and test bypass behavior.
- RLS policies must enforce row scope. UPDATE requires SELECT visibility plus both USING and WITH CHECK constraints. Views must use security_invoker where supported or remain inaccessible to client roles.
- The `permissions.is_sensitive` flag is metadata only; it does not implement field-level authorization.

## Not included in this baseline
- Exact table-to-module mapping and per-table policy expressions; these require the detailed physical schema and relationship map.
- Final direct-user-grant workflow, expiry columns, and delegation data model.
- Production grant list and migration. These remain gated on executable tests and review.
