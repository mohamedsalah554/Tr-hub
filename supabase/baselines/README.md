# TR Hub schema baseline snapshot

This directory contains a **catalog-derived snapshot** of the project-owned `trhub` schema.

## File

- `trhub_schema_baseline_v1.sql` — snapshot captured from the live PostgreSQL catalogs on 2026-12-08.

## Critical safety rules

- This is **not** a recovered copy of historical migrations 0002–0010.
- This file is intentionally outside `supabase/migrations/`; Supabase CLI must not apply it automatically.
- Never run it against the existing live project. It creates existing object names and is not an in-place upgrade.
- Never use it to reset, replace, or rewrite `supabase_migrations.schema_migrations`.
- It contains schema definitions only. No member, account, role assignment, login, session, audit, or other production rows are included.
- Supabase-managed schemas such as `auth`, `storage`, `realtime`, `vault`, and platform internals are excluded.

## Captured scope

The snapshot contains:
- 13 project-owned tables;
- 69 table constraints (including primary keys, unique/check/foreign-key/exclusion constraints);
- 35 non-constraint indexes (constraint-backed indexes are created by their constraints);
- 3 project-owned trigger functions;
- 6 user-defined triggers;
- RLS enabled on all 13 tables;
- no RLS policies and no table/sequence/function grants to API roles at capture time.

Required project extension dependencies are declared for `pgcrypto`, `citext`, and `btree_gist`, installed in the Supabase `extensions` schema. Other platform extensions are deliberately not recreated.

## Intended verification workflow

1. Start a disposable, clean Supabase local database with the standard Supabase roles (`anon`, `authenticated`, `service_role`) and `postgres`.
2. Apply this file only to that empty disposable database, using a privileged local database connection and stop-on-error mode, e.g. `psql -v ON_ERROR_STOP=1 -f supabase/baselines/trhub_schema_baseline_v1.sql`.
3. Query PostgreSQL catalogs and compare the resulting `trhub` tables, columns, constraints, indexes, routines, triggers, RLS flags, policies, and grants with the captured source inventory.
4. Run behavioral tests for the member-position date exclusion, single-holder trigger, audit immutability, updated-at triggers, and fail-closed RLS/grants.
5. Record the actual test commands, environment versions, outputs, and any differences before marking the baseline verified.

The baseline was applied successfully to a disposable PostgreSQL 17.12 database in GitHub Actions. The catalog assertions and behavioral assertions passed on 2026-12-08. Run: [baseline clean-room verification](https://github.com/mohamedsalah554/Tr-hub/actions/runs/48058987386).

Verified in that run:
- all 13 tables, 69 constraints, 35 non-constraint indexes, 3 functions, and 6 triggers were created;
- RLS was enabled on all 13 tables, with zero policies;
- API roles had no schema USAGE or table SELECT grants;
- the single-holder trigger, overlapping-date exclusion constraint, updated-at trigger, and audit append-only trigger all behaved as expected.

Scope limitation: this is a clean PostgreSQL 17.12 database with the project-required extensions and Supabase API role names, not a full Supabase local stack. It does not verify Supabase Auth, platform-managed schemas, edge functions, or migration-ledger reconciliation. The baseline is verified for this clean-room schema scope only; do not apply it to the live project.

## Existing-project migration history

The live project has applied migration versions 0002–0011, while the current repository contains only the 0011 source. This baseline does not repair that historical gap. For existing environments, a separate, tested ledger-reconciliation procedure is required. Any such procedure must first be proven on a disposable clone and separately approved before production use.


## Full Supabase local-stack verification

The catalog-derived baseline was also applied successfully to a disposable **full Supabase local stack** in GitHub Actions on 2026-12-08. The workflow started the complete local stack, confirmed the platform schemas and standard API roles were available, applied the baseline to the disposable database, passed the catalog/security assertions and behavioral tests, and stopped the stack successfully. Run: [full Supabase local-stack verification](https://github.com/mohamedsalah554/Tr-hub/actions/runs/48060692030).

This extends the clean-room result to compatibility with the local Supabase stack and its platform-managed schemas/roles being present. It does **not** verify or reconcile the repository's historical migration sequence, does not test Auth sign-in/session flows or Edge Functions, and does not authorize applying the baseline to the live project. The live Supabase project and its migration ledger remained untouched.
