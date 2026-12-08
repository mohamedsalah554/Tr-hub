# TR Hub — Physical Design Readiness Review
**Review date:** 2026-12-08  
**Repository:** mohamedsalah554/Tr-hub, branch main  
**Database:** Supabase PostgreSQL 17.12, project ref rdukbgwaxfrjqnhvnhvi  
**Mode:** Repository/documentation review plus read-only live catalog inspection  
**Decision:** **NOT READY for executable full-system DDL or live migration**

## 1. Executive result
The approved logical direction and many EPM-specific decisions are mature, but the physical design is not implementation-ready as a complete system. This review records remaining cross-module, migration-source, field-dictionary, security, and test prerequisites. It is a readiness assessment, not a migration authorization. No live Supabase schema, policy, grant, function, trigger, account, Auth setting, or application data was changed.

## 2. Verified live database baseline
Read-only inspection confirms:

| Item | Verified result |
|---|---:|
| PostgreSQL version | 17.12 |
| Existing tables in trhub | 13 |
| Existing IAM tables with RLS enabled | 13 / 13 |
| RLS policies in trhub | 0 |
| anon/authenticated table grants in trhub | 0 |
| Foreign-key constraints | 30 |
| CHECK constraints | 86 |
| Indexes | 58 |
| Unindexed FK columns (leading-index coverage) | 0 |
| Triggers | 8 |
| Routines in trhub/private | 3 |
| EPM tables currently present | 0 |
| EPM parent-module tables currently present | 0 |

The 13 existing tables are IAM-only: members, user_accounts, system_roles, permissions, user_roles, role_permissions, user_permissions, organizational_positions, member_positions, password_reset_log, audit_log, user_sessions, and login_attempts.

The FK-index audit found no unindexed FK columns in the existing IAM schema. This applies only to those 13 tables, not future modules. The three routines are enforce_position_holder_limit, reject_audit_mutation, and set_updated_at. Eight triggers cover audit immutability, leadership-position enforcement, and updated_at behavior. No EPM lifecycle, history/version, or impact-plan invariant trigger exists.

All current IAM tables have RLS enabled, but no policies and no anon/authenticated table grants. This is fail-closed and consistent with the documented security gate; it also means the application must not assume direct client table access is available.

Installed relevant extensions include pgcrypto, citext, and btree_gist. pgcrypto availability does not replace implementation and deterministic testing of the approved canonical snapshot hash helper.

## 3. Repository and migration-source audit
The repository currently contains one SQL migration file: 20261208070805_tr_hub_0011_allow_multiple_distinct_positions_per_member.sql.

The live Supabase migration history reports ten applied versions, 0002 through 0011. The repository tree does not contain source SQL files for versions 0002 through 0010. The checked-in migration history is therefore incomplete relative to the live database history.

IMPLEMENTATION-STATUS.md also has a stale bullet naming 20261208000100 for migration 0011, while the checked-in and applied version is 20261208070805. The actual repository migration filename matches the live applied version; the stale prose must be corrected.

**Required before any further migration:** recover and verify the exact source SQL for applied migrations 0002–0010 from authoritative deployment history or a trusted backup, restore the files in exact version order, and compare content/checksums where possible. Do not recreate missing migrations from memory or write new migrations on top of incomplete source history.

## 4. Cross-module physical design coverage
The approved system scope contains nine functional groups: IAM; Planning & Projects; Training Management; Evaluation & Performance; Meetings & Approvals; Documents Management; Communication & Notifications; Surveys Management; Reports & Analytics.

The repository contains a detailed EPM physical-design register and security/architecture documents, but not the complete approved Master Database Design v1.0 logical table/field inventories for all nine groups as source-controlled detailed specifications. It also contains no physical DDL/migrations for operational modules 2–9.

EPM's cross-module references are logically mapped to trhub.projects(id), trhub.tasks(id), trhub.training_programs(id), and trhub.documents(id). Those parent tables do not exist in the live schema, and their physical definitions, keys, constraints, indexes, RLS, and migration files are not present in the repository. EPM cannot be migrated before these dependencies are physically defined and created.

**Required:** restore/commit the approved detailed logical designs for modules 2–9, then prepare and approve their field-level physical dictionaries and ordered parent migrations before dependent EPM migrations.

## 5. EPM readiness
### 5.1 Approved design decisions — do not reopen
- 16 core EPM logical entities.
- All EPM lifecycle vocabularies and table-specific transition rules.
- Canonical monthly evaluation periods for KPI measurements and committee reviews.
- Numeric precision and score/weight rules.
- Impact plan/follow-up ownership through Member IDs.
- Measurement-unit catalog vocabulary and Super Admin-only catalog administration.
- Typed baseline measurement and one current baseline per impact indicator.
- Follow-up schedule represented by multiple IMPACT_FOLLOW_UPS rows, not JSON.
- Immutable history/version/correction design and normalized evaluation-version details.
- Five typed recommendation source FKs and eligibility rules.
- Exact logical cross-module FK target names.
- Deferred minimum-one-project-or-program link invariant, including concurrency serialization.
- Actor identity separation: human actor IDs reference user_accounts; evaluated/owned/assigned Member IDs reference members; history actor_kind is User/System/Service.

### 5.2 Documentation inconsistencies reconciled
The physical register contained stale statements contradicting later approvals: baseline/follow-up representation still marked unresolved; lifecycle section still titled unresolved; recommendation source mapping still labelled a proposal; section 19.3 still called the minimum-link invariant open; and EPM history actor was NOT NULL without actor_kind despite the approved System/Service null-actor rule.

These are reconciled in the physical-design register. EPM_RECORD_HISTORY now follows the approved actor contract: constrained actor_kind User/System/Service; User requires a valid user_accounts FK; System/Service requires actor_user_id NULL. Trusted server workflow controls both values.

### 5.3 Remaining EPM physical blockers
1. Complete the field-level dictionary for every core and supporting EPM table: exact name, type, nullability, default, PK/FK, ON DELETE, UNIQUE, CHECK, indexes, audit/version fields, and generated/derived fields.
2. Resolve exact physical column names for all 17 typed subject FKs in EPM_RECORD_HISTORY and EPM_RECORD_VERSIONS against final table definitions.
3. Finalize versionable-field allowlists and snapshot/redaction schemas per record family.
4. Implement deterministic canonical JSON serialization and SHA-256 snapshot writer with deterministic test vectors.
5. Implement transactional invariants: one period per year/month, one evaluation per member/period, completed weight snapshots total exactly 100.00, minimum-one impact-plan link, version/correction lineage, and concurrency-safe replacement.
6. Implement trusted lifecycle workflows and append-only protections; no EPM routines/triggers currently exist.
7. Define and test table-by-table EPM RLS, sensitive-field projections, source/document/task scope checks, and safe Member result projections.
8. Complete index definitions for future query paths, typed source FKs, typed history subjects, event actor/time, correction lineage, and period/indicator lookups.

## 6. Security and authorization readiness
The Permission Catalog and Authorization Architecture define intended deny-by-default behavior; they are not deployed enforcement. Exact table-to-module mappings and record-scope predicates must be specified for every physical operational table before safe RLS policies can be written.

Keep the current zero-policy/zero-client-grant state until protected server gateway, authorization helpers, safe projections, and positive/negative tests are ready. Do not add broad grants or generic policies to make the UI work.

Remaining gates:
- Exact operational table-to-module and committee-scope map.
- Server-side actor resolution from verified Auth subject to one active user_accounts row.
- JWT/session binding and tested revocation freshness.
- Delegation ceiling and expiry semantics; current IAM grant schema does not implement all documented delegation/expiry behavior.
- Super Admin single-holder protection and tested break-glass recovery.
- Safe projections for private evaluations, respondent identities, restricted documents, account/session/audit data.
- Public survey-only endpoint/view; no direct public access to internal tables.
- Executable RLS tests for anon, authenticated, every role, cross-member access, field leaks, invalid transitions, and revocation.

## 7. Constraints, indexes, triggers, and migration sequence
The current IAM baseline has complete FK leading-index coverage. Future index design is not complete and must be derived from approved query/access patterns.

The minimum-link invariant requires DEFERRABLE INITIALLY DEFERRED constraint triggers and per-plan serialization. A normal CHECK cannot enforce it. Completed-weight totals and one-evaluation-per-period also require transaction-boundary validation or an equivalent trusted workflow.

Required dependency sequence:
1. Restore and verify complete applied migration source history.
2. Confirm IAM physical baseline and security posture.
3. Build/verify Planning & Projects parents (projects, tasks).
4. Build/verify Training Management parent (training_programs).
5. Build/verify Documents Management parent (documents) and its document access/version model.
6. Build EPM core and supporting tables after all parent dependencies exist.
7. Build remaining modules and cross-module relationships in dependency order.
8. Add trusted helpers/workflows, deferred triggers, RLS, grants, and safe projections only after table design and tests are complete.
9. Seed only synthetic/reference data using reviewed idempotent seeds.
10. Run local/isolated-branch migration, integrity, RLS, and security tests; inspect diff and backup/rollback plan.
11. Obtain explicit approval before any shared/live migration.

This is a dependency plan, not a final topological migration graph. Produce that graph from the complete FK inventory.

## 8. Test and CI status
EPM-001–EPM-262 are documented acceptance criteria; documentation is not test execution. The repository currently has the organizational-position overlap SQL test and shared IAM unit tests, but no executable EPM migration/RLS suite.

Previous application CI runs recorded in implementation status cover unit tests, typecheck, and frontend build. They do not validate EPM DDL, deferred triggers, RLS, grants, migration replay, backup/restore, or concurrency.

Required test layers: migration replay from empty and verified baseline databases; PK/FK/UNIQUE/CHECK and FK-index verification; all lifecycle allow/deny transitions; deferred trigger and concurrency tests; snapshot hash vectors and immutability/correction lineage; RLS and safe projections for all roles and public survey access; SECURITY DEFINER privilege/search_path tests; client privilege tests; rollback/recovery and backup verification.

## 9. Readiness decision

**Overall: NOT READY for executable full-system DDL or live migration.**

| Area | Assessment |
|---|---|
| Logical scope and major EPM decisions | Approved |
| EPM lifecycle, actor, source, and link design | Approved |
| Current IAM live baseline | Read-only verified |
| Existing IAM FK index coverage | Verified: no missing leading FK indexes |
| Complete source-controlled migration history | Blocked |
| Full nine-module logical specification in repository | Blocked |
| Parent-module physical DDL/dependencies | Blocked |
| Complete EPM field-level physical dictionary | Blocked |
| EPM trigger/workflow DDL | Not implemented |
| Operational RLS and safe projections | Not implemented |
| Executable EPM tests | Not implemented |
| Live migration authorization | Not granted |

## 10. Explicit safety boundary
This review changed GitHub documentation only. It did not execute DDL, create migrations, alter Supabase schema/policies/grants/functions/triggers, create accounts, change Auth, or modify application data. This readiness report and prior design approvals are not permission to modify the live database.
