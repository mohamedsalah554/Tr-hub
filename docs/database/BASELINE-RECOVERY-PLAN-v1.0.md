# TR Hub Database Baseline Recovery v1.0

**Date:** 2026-12-08  
**Status:** BASELINE STRATEGY APPROVED; EXECUTABLE BASELINE NOT YET RELEASED  
**Target:** Supabase PostgreSQL 17.12, project schema `trhub`

## 1. Decision

Use a verified baseline snapshot as the recovery path if the original SQL sources for applied migrations 0002–0010 cannot be recovered.

This is a forward-looking reconstruction of the current project-owned schema state. It is **not** a claim that the missing historical migrations have been recovered, and it must not be represented as their original SQL.

## 2. Verified repository/database mismatch

- Live migration ledger contains ten versions: `20261207175721` through `20261208070805`, corresponding to migrations 0002–0011.
- The repository currently contains one migration source file: `20261208070805_tr_hub_0011_allow_multiple_distinct_positions_per_member.sql`.
- Therefore, source files for applied migrations 0002–0010 are absent from the current `main` tree.
- Do not fabricate those historical files or reuse their version identifiers for new SQL.

## 3. Baseline scope

The baseline is limited to project-owned objects in schema `trhub` and explicitly required extension dependencies.

Include, after exact catalog extraction and review:
- all 13 currently observed `trhub` tables;
- exact columns, data types, nullability, defaults, identity/generated attributes;
- primary, unique, check, exclusion, and foreign-key constraints;
- indexes, including partial and GiST indexes;
- project-owned routines and triggers;
- RLS enabled/forced flags and policy definitions (currently RLS is enabled on all 13 tables and no policies are present);
- explicit schema/table/function grants and revokes required to reproduce the current fail-closed posture;
- required extension declarations and schema placement, after confirming Supabase compatibility;
- only approved static reference data, separated from schema DDL and reviewed independently.

Do not dump or recreate Supabase-managed schemas such as `auth`, `storage`, `realtime`, `vault`, `extensions`, or platform internals as part of the project baseline. Do not copy Auth users, sessions, secrets, storage objects, logs, or production business data into Git.

## 4. Important observed live state

- PostgreSQL: 17.12.
- Project schema: `trhub`.
- 13 project IAM tables exist; all 13 have RLS enabled.
- No RLS policies were found on those 13 tables at the time of inspection.
- The existing project-owned IAM routines include `enforce_position_holder_limit()`, `reject_audit_mutation()`, and `set_updated_at()`.
- Project-owned triggers include audit immutability, organizational-position holder enforcement, and updated-at triggers.
- Operational module tables for Projects, Tasks, Training Programs, Documents, and EPM were not present in the inspected live project schema.
- The live migration ledger must be retained. No history rows are to be deleted, rewritten, or silently marked as newly applied.

These observations are a point-in-time inspection, not a complete executable dump.

## 5. Baseline creation gates

### B0 — Freeze and provenance
- Preserve the current migration ledger and repository state.
- Attempt recovery of original 0002–0010 SQL from trusted backups/dev machines.
- If recovered, compare each source with the live schema before choosing the baseline route.

### B1 — Complete catalog extraction
- Export only project-owned `trhub` definitions.
- Capture exclusion constraints, constraint validation/deferrability, index predicates/opclasses, sequence ownership, comments, policies, grants, function attributes/configuration, trigger enablement, and dependencies.
- Capture extension names/versions/schema placement without copying extension-owned objects.

### B2 — Reproducible baseline SQL
- Create a clearly named baseline migration using the Supabase CLI migration generator.
- The baseline must create the schema from empty state, in dependency order.
- Preserve the current security posture; do not add permissive policies or grants.
- Keep seed/reference data separate and deterministic. Never include production identities or credentials.

### B3 — Clean-room verification
- Apply baseline to a fresh local PostgreSQL/Supabase environment.
- Compare normalized catalog fingerprints against the source snapshot.
- Run SQL tests for constraints, exclusion behavior, trigger behavior, RLS posture, grants, and extension dependencies.
- Verify the current 0011 behavior: the same member cannot hold the same position in overlapping periods, while distinct positions may overlap; leadership-position single-holder enforcement remains independently tested.

### B4 — Migration ledger reconciliation
- Decide and document the exact supported deployment path for an existing project whose ledger already contains 0002–0011.
- Do not reset the live ledger or re-run baseline DDL against the existing project.
- Any baseline adoption/ledger reconciliation must be tested against a disposable clone and separately approved before production use.

### B5 — Future module migrations
- Only after B0–B4 and the logical/physical design gates are satisfied, create forward-only migrations for the approved modules.
- Build and test in dependency order. Keep live Supabase unchanged until a separate deployment approval.

## 6. Current blockers

1. Complete catalog extraction and executable baseline SQL have not yet been produced.
2. Original applied migration sources 0002–0010 remain unavailable in the current repository.
3. Canonical detailed logical inventories for all nine modules are not fully restored/reconciled.
4. Local clean-room rebuild and schema fingerprint comparison have not been run.
5. The existing-project ledger reconciliation strategy has not been validated on a disposable clone.

## 7. Safety constraints

- No live Supabase DDL, policy, grant, routine, trigger, Auth, account, or data changes are authorized by this baseline documentation.
- Do not drop, truncate, reset, or rewrite `supabase_migrations.schema_migrations`.
- Do not add broad `anon` or `authenticated` grants or policies to make tests pass.
- Do not treat a successful documentation commit as proof that the database has been rebuilt or migrated.
- Mark every test as NOT RUN until it has actually executed and its result is recorded.

## 8. Acceptance criteria

- [ ] Exact schema-only baseline is generated from verified catalog metadata.
- [ ] No Supabase-managed/platform schema is recreated.
- [ ] Baseline succeeds on a clean local environment.
- [ ] Normalized project-schema fingerprint matches the captured source state.
- [ ] RLS remains enabled on all 13 current project tables, with no unintended policies/grants.
- [ ] All constraints, indexes, routines, triggers, and extension dependencies match.
- [ ] Migration ledger reconciliation is proven on a disposable clone.
- [ ] CI runs SQL lint/static checks and database integration tests.
- [ ] A separate explicit approval is obtained before any live deployment.

**Readiness:** NOT READY for executable baseline release or live application. The approved action at this stage is catalog recovery, baseline authoring, and clean-room verification only.
