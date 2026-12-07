# Authentication Implementation Contract

## Purpose
This document translates the approved username/password authentication decisions into an implementation contract. It is not authorization to deploy functions or change the live database.

## Approved behavior
- Users sign in with a username and password; the interface must not ask for or display an email address.
- There is no public self-registration in v1.
- Passwords are stored and verified only by Supabase Auth. Never store password material in the internal schema, logs, browser storage, or application records.
- New accounts begin in a pending state and must complete the required first-login password change before normal use.
- Temporary passwords are generated server-side and shown only once to an authorized account creator.
- Authorized administrators perform password resets; there is no email-based self-service recovery in v1.
- A user may end their current session. Super Admin may revoke one or all sessions.
- Disabled, locked, and archived accounts cannot authenticate or perform protected actions.
- The application must never expose synthetic internal email addresses, Auth identifiers that are not needed by the client, or service-role credentials.

## Login flow
1. Browser sends username and password to the dedicated login Edge Function over HTTPS.
2. Function validates input shape and applies rate limiting / login-attempt controls.
3. Function resolves the username to the internal account and its server-managed Auth identity.
4. Function verifies account lifecycle status before attempting authentication.
5. Function uses Supabase Auth credentials server-side and returns only the supported session response.
6. Every protected operation validates the authenticated identity, current account status, and authorization scope.
7. First-login password change is enforced before the user can access normal application modules.

## Internal identity mapping
- Synthetic Auth email values, if retained as the bridge required by Supabase Auth, are derived and managed server-side from an immutable internal identifier.
- The synthetic domain and normalization rules must be validated before production use.
- Username uniqueness, case normalization, and reserved-name rules must be explicit and tested.
- Never accept a client-supplied synthetic email or account ID as proof of identity.

## Planned server functions
| Function | Responsibility |
|---|---|
| auth-login | Username resolution, lifecycle checks, throttling, and Auth sign-in |
| auth-session-check | Validate current session and account lifecycle |
| auth-refresh | Refresh only through the approved session flow |
| auth-logout | End current session and record the event |
| admin-account-create | Create pending account and Auth identity safely |
| admin-password-reset | Issue a temporary password and require change |
| admin-session-revoke | Revoke selected or all sessions for an account |

Function names are proposed implementation identifiers; final request/response schemas must be versioned before deployment.

## Failure and recovery requirements
- Provisioning must be atomic from the application's perspective: a partial failure must not leave an enabled orphan Auth identity or an active internal account without a valid identity.
- Errors returned to the browser must not reveal whether a username exists.
- Login throttling must avoid permanent account lockout as a denial-of-service vector.
- Audit events must exclude passwords, temporary passwords, access tokens, refresh tokens, and synthetic emails.
- Deleting an application session row alone is not sufficient to revoke an Auth JWT. Revocation must use the Auth/session mechanism and server-side lifecycle checks; access-token lifetime must be bounded by the approved security design.

## Required tests before rollout
- Valid username/password for an active account.
- Invalid username and invalid password return equivalent public errors.
- Pending account cannot enter normal modules before password change.
- Locked, disabled, and archived accounts are denied.
- Repeated failures trigger throttling without leaking account existence.
- Username normalization and uniqueness are deterministic.
- A client cannot substitute another account ID or synthetic email.
- Logout ends the current session; Super Admin revocation blocks subsequent protected operations.
- Provisioning failures do not leave orphan or partially active identities.
- No secret or credential appears in logs, API responses, browser storage, or audit records.

## Deployment gates
1. Reconcile this contract with the live IAM columns and approved detailed design.
2. Finalize request/response schemas and error codes.
3. Implement and test server-side helpers in an isolated development environment.
4. Add authorization and RLS policies only after positive and negative policy tests exist.
5. Review Auth settings and session revocation behavior.
6. Deploy functions and migrations only after backup, rollback, and explicit environment verification.

## Explicitly out of scope for this increment
- No live migrations, grants, RLS policies, Auth configuration changes, Edge Function deployment, or account creation.
- No production credentials or secrets committed to the repository.
