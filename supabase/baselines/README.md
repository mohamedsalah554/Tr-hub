# TR Hub schema baseline snapshot

This directory contains a **catalog-derived snapshot** of the project-owned `trhub` schema.

## File

- `trhub_schema_baseline_v1.sql` — snapshot captured from the live PostgreSQL catalogs on 2026-12-08.

## Critical safety rules

- This is a **final-state catalog snapshot**, not a replay of historical migrations 0002–0011. Their effects are already represented in this schema.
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

## Migration provenance and bootstrap path

The original SQL bodies for migrations 0002–0010 were recovered from the live migration ledger's `statements` arrays and restored to `supabase/migrations/`; migration 0011 was already present. The repository does not contain the original initial-schema (0001) SQL.

**Do not apply migrations 0002–0011 after this baseline.** The baseline already contains their final effects, and some historical statements would conflict with the final objects.

For a clean environment, the selected route is:
1. Apply this baseline to a disposable/approved empty Supabase database.
2. Record versions 0002–0011 as already represented using `supabase migration repair <versions> --status applied` against that environment only.
3. Run `supabase migration list` and verify the local files and ledger align.
4. Apply only future forward migrations after 0011.

The CI workflow tests this ledger-adoption sequence with `--local` on a disposable full Supabase stack. This metadata operation does not execute historical SQL. Never run it against the existing live project as part of local verification; the live ledger already contains 0002–0011.


## Full Supabase local-stack verification

The catalog-derived baseline was also applied successfully to a disposable **full Supabase local stack** in GitHub Actions on 2026-12-08. The workflow started the complete local stack, confirmed the platform schemas and standard API roles were available, applied the baseline to the disposable database, passed the catalog/security assertions and behavioral tests, and stopped the stack successfully. Run: [full Supabase local-stack verification](https://github.com/mohamedsalah554/Tr-hub/actions/runs/48060692030).

This extends the clean-room result to compatibility with the local Supabase stack and its platform-managed schemas/roles being present. It does **not** verify or reconcile the repository's historical migration sequence, does not test Auth sign-in/session flows or Edge Functions, and does not authorize applying the baseline to the live project. The live Supabase project and its migration ledger remained untouched.


## Scope of the migration-ledger CI test

The full local-stack workflow now validates the baseline bootstrap followed by metadata-only migration history adoption in the disposable local database. It does not replay 0002–0011 SQL and does not modify the hosted Supabase project. A successful run demonstrates the CLI's local ledger behavior and timestamp alignment, not equivalence to the original 0001 bootstrap SQL.
