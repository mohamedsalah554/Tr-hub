# TR Hub — Physical Implementation Plan v1.0
**Prepared:** 2026-12-08  
**Status:** Execution plan; not migration authorization  
**Target:** Supabase PostgreSQL 17.12, schema trhub

## 1. Objective and safety boundary
Convert the approved nine-module logical design into reviewed, reproducible PostgreSQL physical implementation. Work proceeds in dependency order, with a source-controlled migration chain, exact field dictionaries, integrity constraints, indexes, trusted workflows, RLS, safe projections, and executable tests.

This plan authorizes documentation and local/disposable-environment preparation only. It does not authorize applying migrations to the shared/live Supabase project. No live changes are permitted until a separate explicit approval after local tests, diff review, backup, and rollback review.

## 2. Current verified baseline
- Live migration history: versions 20261207175721 (0002) through 20261208070805 (0011), ten applied versions.
- Original SQL statements for 0002–0010 have now been recovered read-only from `supabase_migrations.schema_migrations.statements` and restored under `supabase/migrations/`; 0011 was already present.
- All ten files 0002–0011 were fetched back from GitHub and verified present. Clean bootstrap/replay and local-vs-remote CLI comparison remain to be run.
- Current `trhub` schema contains 13 IAM tables, all with RLS enabled; no EPM or operational parent-module tables are present.
- Current live schema has 30 FKs, 86 CHECK constraints, 58 indexes, 8 triggers, 3 routines; FK leading-index audit found no missing coverage.
- Current RLS policy count is zero and anon/authenticated direct table grants are zero. Preserve this deny-by-default posture.
- Relevant installed extensions include pgcrypto, citext, and btree_gist.

## 3. Non-negotiable gates
### Gate G0 — Migration provenance
**SOURCE RECOVERY CLOSED; REPLAY VERIFICATION IN PROGRESS.** Exact SQL statements for versions 0002–0010 were recovered from the live migration ledger's `statements` arrays without modifying the database, then restored with their original timestamps/names. All ten files 0002–0011 were fetched back from GitHub and verified present. See `docs/database/MIGRATION-PROVENANCE-AND-BASELINE-ADOPTION-PLAN-v1.0.md` for evidence. Remaining G0 work: compare CLI local/remote history, validate the 0001/bootstrap prerequisite, and prove clean ordered replay on disposable Supabase. Do not add migration 0012 until these checks pass.

### Gate G1 — Logical specification source of truth
**CLOSED FOR ENTITY INVENTORY / OPEN FOR FIELD-LEVEL RECONCILIATION.** The original Library source artifacts have been recovered. The approved nine-module entity inventories are now traceable:
- IAM: 13 live baseline tables plus approved logical/security source catalog.
- Planning & Projects: 16 approved logical entities mapped to 19 physical tables after typed task-context links and assignment-history separation.
- Training Management: 18 approved entities.
- EPM: 16 approved core entities plus approved supporting structures.
- Meetings & Approvals: 9 entities.
- Documents Management: 8 entities.
- Communication & Notifications: 9 new entities; reuse IAM NOTIFICATIONS.
- Surveys Management: 11 entities.
- Reports & Analytics: 7 entities.

Detailed reconciliation artifacts:
- `docs/database/LOGICAL-SOURCE-CATALOG-v1.0.md`
- `docs/database/physical-design/PLANNING-PROJECTS-SOURCE-RECONCILIATION-v1.0.md`
- `docs/database/physical-design/PLANNING-PROJECTS-v1.0-PHYSICAL-DATA-DICTIONARY.md`
- `docs/database/physical-design/EPM-v1.0-PHYSICAL-DATA-DICTIONARY-AND-DEPENDENCY-AUDIT.md`
- `docs/database/physical-design/MODULES-5-9-SOURCE-RECONCILIATION-v1.0.md`

G1 entity inventory is closed; field-level reconciliation, especially Training Management and the exact IAM logical-to-physical source, continues under G2. This does not authorize DDL.

### Gate G2 — Physical data dictionaries
**IN PROGRESS.** For every table, specify: schema/name; purpose; PK; every column/type/nullability/default/generated rule; FK target and ON DELETE behavior; UNIQUE/CHECK/exclusion constraints; indexes; audit/version columns; sensitivity classification; lifecycle; retention/archive behavior; RLS scope; and expected query patterns.

Current status:
- P&P: source-reconciled core-field dictionary for all 19 physical tables; unresolved nullability/defaults, lifecycle values, and audit fields explicitly listed.
- EPM: 16 core entities and supporting typed structures documented; parent modules and some field mappings remain dependencies.
- Modules 5–9: recovered field/type/check proposals documented; functional gaps and per-table audit/RLS details remain.
- Training Management: 18 entity inventory and source core fields transcribed into `docs/database/physical-design/TRAINING-MANAGEMENT-v1.0-PHYSICAL-DATA-DICTIONARY.md`; exact enrollment states and physical details remain open.
- IAM: live schema verified; exact source-to-live field reconciliation and provenance still require completion.

No physical table name, field, or relationship may be guessed from an incomplete summary.

### Gate G2 — Physical data dictionaries
For every table, specify: schema/name; purpose; PK; every column/type/nullability/default/generated rule; FK target and ON DELETE behavior; UNIQUE/CHECK/exclusion constraints; indexes; audit/version columns; sensitivity classification; lifecycle; retention/archive behavior; RLS scope; and expected query patterns.

No physical table name, field, or relationship may be guessed from an incomplete summary.

### Gate G3 — Dependency graph and migration order
**IN PROGRESS (SOURCE-DERIVED GRAPH DOCUMENTED).** A cross-module FK dependency register now exists at `docs/database/physical-design/CROSS-MODULE-DEPENDENCY-GRAPH-v1.0.md`. It captures known parent dependencies, cross-module cycles, and provisional migration batches. It is not yet a final machine-generated topological graph because Training/IAM physical nullability and some typed FK details remain open.

Generate the final machine-reviewable graph from the closed physical dictionaries. Confirm parent physical DDL before dependent modules. The graph must handle intentional cycles (for example documents/current versions, meeting minutes/document links, and task-meeting links/meeting decisions) by staged FK addition or deferred validation, never by dropping referential integrity.

### Gate G4 — Integrity and query design
Specify and test all PK/FK/UNIQUE/CHECK/exclusion constraints, partial indexes, query indexes, deferred invariants, and concurrency locks. Required EPM rules include:
- one evaluation per member and period;
- one period per calendar year/month;
- completed evaluation weight snapshots total exactly 100.00 at transaction boundary;
- impact plan has at least one valid project/program link at commit;
- typed history/version subjects identify exactly one real EPM record;
- snapshot version chains and correction links are same-family, monotonic, non-branching, and applied atomically;
- measurement/KPI replacement only supersedes the prior current row after replacement verification.

### Gate G5 — Trusted workflows and immutable history
Implement server-controlled lifecycle transitions, actor/time assignment, append-only event history, immutable snapshots, correction lineage, idempotency, and atomic state transitions. Clients must not directly write lifecycle state, actor identity, timestamps, snapshots, or history.

Use the approved actor mapping: human actor identity -> `user_accounts(id)`; business Member identity -> `members(id)`; history `actor_kind` is constrained to User/System/Service with User requiring an account FK and autonomous System/Service requiring NULL actor_user_id.

### Gate G6 — Authorization and privacy
**DESIGN MATRIX IN PROGRESS.** The P&P matrix exists at `docs/security/RLS-RECORD-SCOPE-MATRIX-v1.0.md`; the companion modules 3–9 matrix is at `docs/security/RLS-RECORD-SCOPE-MATRIX-MODULES-3-9-v1.0.md`. Both are design artifacts only. Reconcile every physical table/column and final FK scope before policy SQL. Build a table-by-table permission/scope matrix before RLS. Keep Super Admin as sole global authority; System Admin receives only explicitly delegated technical permissions; Deputy Admin receives broad operational scope within the committee; Member access remains assigned/participating/personal with approved published-plan read exceptions.

Implement and test:
- verified Auth subject -> active user_accounts resolution;
- committee and record scope checks;
- independent authorization for linked source/document/task records;
- safe projections for private evaluations, surveys, documents, accounts, sessions, and audit data;
- public survey-only access without exposing internal tables;
- server-side revocation and delegation expiry behavior;
- no broad client grants or generic allow policies.

### Gate G7 — Executable tests and CI
Acceptance criteria are not test results. Build automated disposable-database tests for migration replay, constraints, lifecycle transitions, concurrency, hash determinism, immutability, correction lineage, RLS, grants, safe projections, role boundaries, public survey access, and migration recovery.

Run from an empty database and from the verified IAM baseline. Record exact commands, versions, outputs, and commit SHA. Do not claim a test passed unless it actually ran.

### Gate G8 — Deployment readiness and separate approval
Before any shared/live deployment: inspect migration diff, prove clean replay, run all tests, verify backup and rollback/recovery, review grants/RLS/security-definer routines, and present exact planned changes. Obtain a separate explicit user approval for the target environment and migration batch.

## 4. Module implementation sequence
This is the proposed planning sequence; final ordering is subject to the complete FK graph:
1. IAM baseline verification and migration provenance.
2. Planning & Projects parent tables and trusted workflows.
3. Training Management parent tables and workflows.
4. Documents Management parent tables, versions, access rules, and audit.
5. EPM core entities and typed cross-module links.
6. Meetings & Approvals.
7. Communication & Notifications.
8. Surveys Management, including the separately isolated public survey surface.
9. Reports & Analytics, based only on approved/safe source projections.
10. Cross-module RLS, trusted helper routines, seed data, and integration tests in dependency-aware batches.

Shared IAM and authorization primitives may be designed in parallel, but no new shared migration is applied until G0 is closed.

## 5. EPM-specific implementation checklist
- Complete field-level definitions for all 16 core EPM entities and typed relationship/support tables.
- Add four approved supporting history/version tables: EPM_RECORD_HISTORY, EPM_RECORD_VERSIONS, EPM_CORRECTION_LINKS, EPM_EVALUATION_VERSION_DETAILS.
- Define exact typed FK columns for all 17 history/version subject families.
- Define canonical snapshot serialization and pgcrypto SHA-256 writer with deterministic test vectors.
- Define per-family snapshot allowlists and sensitive-field redaction.
- Implement all independently approved lifecycle state machines; do not unify same-looking statuses across tables.
- Implement deferred impact-plan project/program minimum-link constraint triggers with per-plan serialization.
- Implement member evaluation weight total validation at transaction boundary.
- Implement source-state validation for the five typed PERFORMANCE_RECOMMENDATIONS source FKs.
- Add indexes from query plans and FK/partial-index requirements.
- Implement exact RLS scope and safe member result projections.

## 6. Work tracking
| Gate | Status | Exit evidence |
|---|---|---|
| G0 Migration provenance | SOURCE RECOVERED / BASELINE-LEDGER ADOPTION TEST PENDING | Exact 0002–0011 SQL restored from ledger; verify disposable baseline + metadata-only ledger adoption |
| G1 Logical source catalog | CLOSED (entity inventories) | Nine approved inventories reconciled; field-level work continues in G2 |
| G2 Physical dictionaries | IN PROGRESS | Complete per-table dictionaries with unresolved decisions closed |
| G3 Dependency graph | NOT STARTED | Verified FK graph and migration order |
| G4 Constraints/indexes | NOT STARTED | DDL plus executable integrity/concurrency tests |
| G5 Trusted workflows/history | NOT STARTED | DDL, routines, and transition/immutability tests |
| G6 RLS/privacy | DESIGN IN PROGRESS | P&P and modules 3–9 scope matrices documented; final column map, trusted helpers, policies and tests pending |
| G7 CI/test proof | NOT STARTED | Reproducible successful test report |
| G8 Deployment approval | NOT AUTHORIZED | Separate explicit approval |

## 7. Immediate next action
Complete G0 by proving the disposable clean-environment path: apply the final-state baseline, record versions 0002–0011 as applied in the disposable local ledger only, and verify `supabase migration list --local`. Do not execute 0002–0011 SQL on top of the baseline. The existing live project already has all ten versions recorded; keep production read-only during this test.
