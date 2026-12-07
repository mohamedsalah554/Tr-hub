# IAM Permission Matrix — implementation baseline v0.2

## Status and interpretation
This is a conservative implementation baseline derived from the approved access-control decisions. It is not a final grant list and must not be translated directly into database grants or RLS policies until each permission has positive and negative tests.

## Technical roles

| Capability | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| Manage system settings | Yes | Only explicitly delegated settings | No | No |
| Manage accounts and credentials | Yes | Granular permissions only, after approval | No | No |
| Manage roles and permissions | Yes | Only explicitly delegated permissions | No | No |
| Revoke other users sessions | Yes | No by default | No | No |
| Operate modules 2–9 | Yes | Within granted permissions | Broad operational scope | Own/assigned/participating/shared records |
| View audit log | Yes | Only if explicitly granted | No | No |
| Export committee data | Yes | No by default | No | No |
| Approve workflow items | According to assigned workflow | According to assigned workflow | Only explicitly assigned approvals | No, unless a workflow explicitly assigns it |

## Mandatory permission boundaries
- Deny by default; a role grants no capability that is not explicitly represented by an active permission.
- Keep view, create, update, publish, approve, archive, and export separate.
- Deputy Admin must not inherit IAM, security, account lifecycle, session revocation, audit, or export capabilities.
- Member row access requires a verified relationship: owner, assignee, participant, or explicit share. No committee-wide read by default.
- Public survey access is token-scoped and limited to the published survey and its submission endpoint.
- Organizational positions do not automatically grant technical roles.
- Sensitive fields require field-level controls; row-level access alone is insufficient.

## Known reconciliation items before implementation
1. Remove audit.view from deputy_admin unless a new explicit decision approves it.
2. Replace coarse iam.accounts.manage with granular account create, update, disable/lock, reset-password, and session-revoke permissions.
3. Separate report/dashboard viewing from data export.
4. Define which roles may publish/close programs, issue certificates, publish evaluations, manage documents, and approve requests.
5. Define explicit record relationships for member-scoped RLS.
6. Define field-level handling for phone numbers, evaluation answers, survey respondent identity, and private notes.
7. Confirm exact System Admin delegated settings and operational boundaries.

## Required authorization tests
For every permission and record scope, test both allowed and denied cases through the server/API path (not only UI visibility). Include cross-member ID substitution, revoked grants, inactive roles/permissions, archived records, and public survey token misuse.