# Implementation Status

## Current increment — Foundation and dashboard shell
- Repository documentation and security guardrails added.
- React + TypeScript + Vite single-app workspace initialized.
- Arabic RTL dashboard shell and module navigation added.
- Shared domain primitives package initialized.
- Username/password authentication implementation contract documented.
- GitHub Actions workflow added for typecheck and build.

## Explicitly not implemented yet
- Authentication and username resolver.
- Member/account provisioning.
- RBAC enforcement and RLS policies.
- Operational CRUD for the nine modules.
- Supabase Edge Functions.
- Production deployment and custom domain.

## Database safety
The existing Supabase project contains the IAM foundation tables and seed rows. RLS is enabled, and no RLS policies or Edge Functions have been confirmed in the current inspection. No database migration, grant, policy, Auth setting, account, or production data was changed in this increment.

## Next implementation sequence
1. Reconcile detailed IAM and permission design against the live schema.
2. Finalize API request/response contracts and account lifecycle behavior.
3. Define and test server-side authorization helpers and RLS policy matrix.
4. Implement username/password resolver and account lifecycle functions in an isolated development environment.
5. Build authenticated application shell and member administration.
6. Implement modules 2–9 in approved dependency order.
7. Add integration, authorization, and end-to-end tests before deployment.

## Latest IAM foundation increment
- Added shared IAM application contracts for member summaries, account summaries, roles, permissions, and account provisioning inputs/results.
- Added deterministic username normalization and basic account lifecycle gate helpers.
- Added a conservative v0.2 permission-matrix baseline with unresolved decisions and mandatory authorization test cases.
- These are domain contracts and planning artifacts only; they do not enable authentication, grants, RLS policies, or live account provisioning.
- CI verification for these latest commits is pending.

## IAM domain test increment
- Added unit tests for username normalization and allowed username format.
- Added lifecycle tests distinguishing authentication eligibility from application access, including first-login password-change gating.
- CI now runs unit tests before TypeScript checks and production build.
- These tests cover pure domain helpers only; they do not replace server-side authorization, RLS, or integration tests.
