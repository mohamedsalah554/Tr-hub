# Migration Provenance & Baseline Adoption Plan v1.0
Date: 2026-12-08
Repository: `mohamedsalah554/Tr-hub`
Supabase project ref: `rdukbgwaxfrjqnhvnhvi`

## 1. Executive decision

The exact historical SQL source for applied migrations 0002–0010 has not been recovered from the current repository history, available branches, pull requests, artifacts, or repository search. Do not recreate those files from migration names or infer their SQL from the current catalog.

The live project is healthy on PostgreSQL 17.12. Its migration ledger contains ten applied versions (0002–0011). The repository currently contains only the SQL file for 0011. The live `trhub` schema contains 13 IAM tables, RLS is enabled on all 13, and the current IAM catalog-derived baseline has passed both clean PostgreSQL and disposable full Supabase local-stack verification.

The catalog-derived baseline is a verified schema snapshot, not a recovered historical migration sequence and not a production upgrade script.

## 2. Evidence captured

### Live project (read-only inspection)
- Project status: `ACTIVE_HEALTHY`.
- PostgreSQL: `17.12.0.002`.
- Applied migration ledger:
  - `20261207175721` — `tr_hub_0002_lock_down_internal_api_surface`
  - `20261207183303` — `tr_hub_0003_index_foreign_key_columns`
  - `20261207223201` — `tr_hub_0004_prevent_duplicate_active_access_grants`
  - `20261207223252` — `tr_hub_0005_seed_initial_iam_role_permission_matrix`
  - `20261207223453` — `tr_hub_0006_allow_multiple_committee_members`
  - `20261207223553` — `tr_hub_0007_restrict_internal_function_execution`
  - `20261207232208` — `tr_hub_0008_remove_duplicate_active_grant_indexes`
  - `20261207232259` — `tr_hub_0009_relocate_extensions_out_of_public`
  - `20261207232324` — `tr_hub_0010_enforce_rls_on_future_internal_tables`
  - `20261208070805` — `tr_hub_0011_allow_multiple_distinct_positions_per_member`
- Current `trhub` schema: 13 IAM tables, RLS enabled across all 13.
- Existing system-role and permission reference data is present; member/account and operational tables were observed empty in the prior catalog audit. Never infer that all project data is empty.
- No changes were made to the live project during this inspection.

### Repository provenance and recovery
- `supabase/migrations/` contains all ten files for versions 0002–0011.
- The exact SQL statements for 0002–0010 were recovered from the live ledger's `statements` arrays. The restored files preserve the original SQL bodies; repository files add only the final newline and explanatory comments where applicable.
- Migration 0011 was already present and its SQL body matches the ledger statement.
- No SQL was inferred from migration names or reconstructed from the current catalog.
- The initial schema creation (historically described as 0001/base schema) has no recovered migration file or trusted original SQL source. The catalog-derived baseline is the replacement bootstrap artifact for clean environments, not proof of the original 0001 SQL.
- Historical SQL source recovery for 0002–0011: **CLOSED**. Historical replay from empty state: **NOT THE SELECTED STRATEGY**.

### Baseline verification
- Clean PostgreSQL 17 baseline verification passed.
- Disposable full Supabase local-stack verification passed: https://github.com/mohamedsalah554/Tr-hub/actions/runs/48060692030
- These tests validate the baseline's catalog shape and selected behavior in disposable environments. They do not prove historical migration equivalence, live backup recoverability, production upgrade safety, Auth login flows, or application-wide readiness.

## 3. Non-negotiable invariants

1. Never invent or backfill migrations 0002–0010.
2. Never delete, rewrite, renumber, or manually fabricate rows in `supabase_migrations.schema_migrations`.
3. Never apply the catalog snapshot as an ordinary upgrade to a database that already contains its objects.
4. Never drop/recreate the `trhub` schema or existing IAM tables as a shortcut.
5. Preserve existing role/permission seed records and all production data.
6. Keep current RLS fail-closed behavior (RLS enabled, no API policies/grants) until the complete authorization gateway, safe projections, and policy tests are approved and ready.
7. Keep the baseline outside `supabase/migrations/` until an explicit, tested adoption/bootstrap mechanism exists.
8. Any new migration must have a timestamp later than the currently applied latest version and must be forward-only.
9. No auth users, sessions, passwords, or credentials may be created or altered as part of baseline adoption.
10. The existing live project is not considered deployable merely because the schema baseline passes local tests.

## 4. Target strategy: two distinct paths

### Path A — Existing live project
The live project already has the catalog represented by the verified baseline. It must **not** re-run the baseline DDL.

1. Capture a provider-managed backup/PITR recovery point using the Supabase dashboard or supported backup facility.
2. Verify backup completion, timestamp, retention, and the documented restore procedure. A backup is not accepted merely because a button was clicked.
3. Capture a read-only pre-deployment fingerprint of the complete owned `trhub` catalog: tables, columns/types/defaults, constraints, indexes, functions, triggers, RLS flags, policies, grants, extensions, and migration ledger.
4. Compare the live fingerprint with the baseline's expected fingerprint and document intentional differences.
5. Develop a forward-only baseline-adoption migration that **validates** the existing schema and fails closed on drift. It must not recreate or mutate existing IAM objects or seed data. It may only add a controlled adoption marker/check after exact validation, and must not rewrite historical ledger rows.
6. Test the exact adoption migration against:
   - a disposable full Supabase stack with the current baseline pre-applied;
   - a clean disposable Supabase stack using the approved bootstrap path;
   - a deliberately drifted stack, which must fail before mutation.
7. Run application-level regression and authorization tests, including denial-by-default checks.
8. Only after all gates pass, apply the forward-only migration to the live project, then re-run catalog/security checks and monitor errors.

### Path B — New or recreated environments
A new environment must start from a deterministic bootstrap path that produces the exact approved IAM baseline before later feature migrations.

1. Use a dedicated bootstrap mechanism based on the verified catalog baseline, with a checksum/version and explicit PostgreSQL/Supabase prerequisites.
2. Validate the resulting catalog before any operational-module migrations run.
3. Establish a new environment's migration tracking through the supported Supabase migration workflow; do not copy production ledger rows or claim the new environment replayed unavailable historical SQL.
4. Document that its provenance is “baseline bootstrap + forward migrations”, not “historical replay of 0002–0011”.
5. Test that a second clean environment can be built reproducibly from the same repository commit.

The bootstrap mechanism is the catalog-derived baseline, followed by recording versions 0002–0011 as applied in the **new environment's local migration ledger only**. This is a metadata adoption step; it does not execute those SQL bodies. CI must prove the command and resulting `supabase migration list` output on a disposable full local stack. A future hosted environment would require a separately reviewed and explicitly approved adoption action; never point this local test procedure at the existing live project.

## 5. Mandatory release gates

| Gate | Required evidence | Current status |
|---|---|---|
| Historical SQL source recovery | Exact trusted source for 0002–0011 | **Passed** (restored from ledger) |
| Baseline reproducibility | Clean PostgreSQL + full local Supabase tests | Passed |
| Existing-live fingerprint | Full catalog comparison against baseline | Partial; requires a dedicated report |
| Backup/PITR | Verified recovery point and restore procedure | Not verified |
| Adoption migration | Tested validate-only forward migration | Not built |
| Clean-environment bootstrap | Baseline + disposable local ledger adoption + migration list | **CI test added; result pending** |
| Auth/application regression | Username/password and end-to-end flows | Not tested |
| RLS/policy readiness | Complete policy matrix and positive/negative tests | Not ready |
| Production rollout | Approved change window, recovery plan, post-checks | Not ready |

## 6. Execution order

1. Preserve current live state and keep all operations read-only.
2. Produce a complete live-vs-baseline catalog diff, including role/permission seed data checksums without exposing secrets.
3. Design and implement the deterministic clean-environment bootstrap in an isolated workspace.
4. Design a validate-only adoption migration for already-provisioned environments.
5. Add CI jobs for clean bootstrap, existing-baseline adoption, drift rejection, migration-ledger assertions, and repeated-build reproducibility.
6. Run application and security regression suites.
7. Verify a provider-managed backup/recovery point and document a tested restore path.
8. If every release gate passes, deploy the forward-only adoption migration to the live project and immediately run post-deployment verification.
9. Keep operational modules 2–9 out of production until their physical DDL, dependencies, trusted workflows, RLS, and tests are individually complete.

## 7. Stop conditions

Stop before any live write if:
- a verified backup/recovery point is unavailable;
- the live schema differs from the expected baseline in an unexplained way;
- the migration would drop, rewrite, or recreate existing objects or data;
- the migration ledger would need manual edits or historical rows;
- clean bootstrap and existing-live adoption do not both pass;
- RLS or API grants would become broader than the approved fail-closed model;
- a test result is missing, ambiguous, or not reproducible.

## 8. Authorization and execution boundary

The user has asked that work continue without repeated check-ins. Proceed autonomously with repository documentation, read-only inspection, isolated test environments, and CI implementation.

This standing instruction does not waive the stop conditions above. In particular, it does not authorize bypassing backup verification, altering historical migration records, or accepting untested/destructive production SQL. If a required provider action cannot be performed by the available tools (such as obtaining and validating a managed backup/restore point), document the exact blocker and leave production unchanged rather than claiming deployment readiness.

## 9. Current conclusion

**Status: BASELINE VERIFIED LOCALLY; PRODUCTION ADOPTION NOT READY.**

The safest path is not to reconstruct old migration files. It is to preserve the live schema, establish a deterministic bootstrap for new environments, and add a tested validate-only forward migration for already-provisioned environments. The two paths must converge on the same catalog fingerprint while keeping the production ledger and data intact.


## Live catalog fingerprint checkpoint — 2026-12-08
A fresh read-only catalog inventory of the live `trhub` schema was compared against the catalog-derived baseline inventory. The following object counts match:
- 13 tables and 122 columns;
- 69 constraints;
- 35 non-constraint indexes;
- 3 project-owned functions;
- 6 user-defined triggers;
- RLS enabled on all 13 tables;
- zero policies and zero table grants to `anon`, `authenticated`, or `service_role`;
- required extensions `pgcrypto`, `citext`, and `btree_gist` are installed in `extensions`.

The exact 13-table name inventory, constraint/index totals, routine names, and trigger names were checked. This is an object-inventory/count fingerprint, not a byte-for-byte comparison of every expression, function body, ACL, or column default. A read-only SQL preflight was added at `supabase/tests/baseline/adoption_preflight.sql`; it validates expected object counts/names and fail-closed API access without changing the database. CI also adds a disposable drift probe to ensure an unexpected extra table is rejected.

The current role/permission seed contains 4 system roles, 6 permission rows, and 12 role-permission rows. `members`, `user_accounts`, and `user_roles` currently have zero rows. These are observed counts, not a declaration that the entire database or platform is empty.

## Backup verification status
The available Supabase integration exposes project, schema, migration, SQL, issue, and branch operations, but does not expose a backup-list/backup-restore verification action. Therefore no provider-managed backup timestamp, retention window, or restore point has been independently verified in this workflow. Supabase's current backup guidance says daily backups are automatic for Pro/Team/Enterprise projects and directs users to Dashboard → Database → Backups; Free projects should maintain external exports. See [Supabase Database Backups](https://supabase.com/docs/guides/platform/backups).

**Production adoption remains blocked** until an actual recovery point is verified through the Supabase Dashboard/Management API and a full exact catalog-definition comparison plus restore test is completed. No live database write or migration-ledger edit was performed.


## Execution decision update — existing project retained (2026-12-08)
The user explicitly chose to continue using the existing Supabase project rather than create a new project/branch. The user also stated that losing the existing project data would not be a blocker if a rebuild became necessary. This authorizes treating backup verification as non-blocking for the current work plan; it does not authorize unnecessary destructive operations. The implementation will proceed in-place with additive, forward-only changes and preserve existing data/ledger wherever practical.

### Latest verification
- Full disposable Supabase local-stack workflow run #48062855220 (https://github.com/mohamedsalah554/Tr-hub/actions/runs/48062855220) completed successfully. All steps passed: stack startup, baseline application, catalog/security assertions, read-only adoption preflight, intentional drift rejection, behavior tests, and stack shutdown.
- The exact read-only adoption preflight SQL was executed against the existing live project rdukbgwaxfrjqnhvnhvi; result: ADOPTION_PREFLIGHT_PASS.
- Existing live migration ledger still contains versions 0002–0011; no ledger rows were edited.
- No live DDL, policy, grant, Auth, or data changes were made by this verification.

### Updated operating path
1. Continue on the existing live Supabase project; do not create a new branch/project.
2. Keep the verified baseline as the schema reference, not as a migration to replay on the populated project.
3. Complete the exact source/design reconciliation and test migration-ledger behavior before adding operational-module DDL.
4. Apply only forward-only, additive migrations after their disposable-stack tests pass; retain existing IAM seed data and fail-closed RLS until the complete authorization implementation is ready.
5. Never fabricate missing historical migrations 0002–0010 or manually edit the migration ledger.

**Current status:** EXISTING LIVE PROJECT RETAINED; LIVE BASELINE PREFLIGHT PASSED; LOCAL FULL-STACK TEST PASSED. Operational-module DDL remains gated by exact approved field dictionaries, dependency resolution, migration provenance handling, trusted workflows, RLS design, and executable tests. The prior backup-verification stop condition is waived by the user's explicit instruction for this project, while destructive operations remain excluded unless strictly necessary and separately assessed.


## Historical migration SQL recovery — 2026-12-08

**Recovery result: SUCCESS.** The original SQL for applied migrations 0002–0010 was recovered read-only from the existing project's `supabase_migrations.schema_migrations.statements` array. The ledger contains one SQL statement for each of the ten versions 0002–0011. The recovered SQL lengths match the committed 0002–0010 files after the repository's final newline (ledger character count is one character longer for each file). Migration 0011 was already present in the repository and its SQL body matches the recorded statement; its file also retains explanatory comments not stored in the ledger statement.

The nine recovered files have been restored under `supabase/migrations/` using their original version timestamps and migration names:
- `20261207175721_tr_hub_0002_lock_down_internal_api_surface.sql`
- `20261207183303_tr_hub_0003_index_foreign_key_columns.sql`
- `20261207223201_tr_hub_0004_prevent_duplicate_active_access_grants.sql`
- `20261207223252_tr_hub_0005_seed_initial_iam_role_permission_matrix.sql`
- `20261207223453_tr_hub_0006_allow_multiple_committee_members.sql`
- `20261207223553_tr_hub_0007_restrict_internal_function_execution.sql`
- `20261207232208_tr_hub_0008_remove_duplicate_active_grant_indexes.sql`
- `20261207232259_tr_hub_0009_relocate_extensions_out_of_public.sql`
- `20261207232324_tr_hub_0010_enforce_rls_on_future_internal_tables.sql`

All ten migration files (0002–0011) were fetched back from GitHub after commit and verified present. No historical SQL was invented. No Supabase migration row was inserted, deleted, repaired, or edited. No live DDL or data mutation was performed.

### Revised migration adoption path
1. Keep the restored historical files byte-faithful to the ledger SQL statement content; comments may be retained as comments only.
2. Run `supabase migration list --remote=rdukbgwaxfrjqnhvnhvi` from a linked local checkout and verify all ten versions align exactly.
3. On a disposable local Supabase stack, apply the final-state catalog baseline. Do **not** execute migrations 0002–0011 on top of it; the snapshot already includes their effects.
4. Copy migration files into the disposable Supabase workspace, use `supabase migration repair <versions> --status applied --local` to record the ten historical versions in that disposable ledger only, then run `supabase migration list --local` and assert all ten align. This tests the selected baseline-adoption route, not historical SQL replay.
5. Run catalog, security, drift, and behavior assertions after ledger adoption.
6. Only after the disposable bootstrap + ledger-adoption test and the existing-live read-only ledger alignment both pass, allow new forward-only migrations after 0011.
7. Do not run `migration repair` or `db push` against the existing live project merely to silence a mismatch. Its ledger already contains 0002–0011; no production ledger operation is needed for this bootstrap test.

### Important remaining nuance
The repository's migrations directory begins at 0002; the original initial-schema SQL is not available as a trusted source. The catalog baseline is a snapshot of the final state after 0011, so applying 0002–0011 after it would be incorrect. The supported new-environment path is baseline bootstrap plus metadata-only recording of 0002–0011 as already represented. Do not describe this as historical replay.


## Bootstrap + migration-ledger adoption CI increment — 2026-12-08

The full Supabase local-stack workflow now adds a dedicated step after applying the final-state baseline:
- copies the ten restored migration files into the disposable Supabase workspace;
- runs `supabase migration repair <0002–0011 versions> --status applied --local`;
- runs `supabase migration list --local`;
- asserts all ten timestamps appear in the local migration list.

This step changes only the disposable local `supabase_migrations.schema_migrations` table. It does not execute the historical SQL bodies and does not connect to the hosted project. It proves the selected clean-environment provenance route: **baseline snapshot + metadata-only adoption + forward migrations**. The live project already has all ten records and is not modified by this workflow.

The workflow run result is pending at the time of this documentation update. A successful result will validate local CLI command compatibility and ledger alignment, but not historical replay or production adoption.
