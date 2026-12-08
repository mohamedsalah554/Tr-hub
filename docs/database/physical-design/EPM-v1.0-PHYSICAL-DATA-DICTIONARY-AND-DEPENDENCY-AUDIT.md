# EPM Physical Data Dictionary & Dependency Audit v1.0

**Prepared:** 2026-12-08  
**Database target:** PostgreSQL 17.12 / schema trhub  
**Status:** Reconciled design dictionary; not executable DDL and not a migration.  
**Authoritative detailed decision register:** EVALUATION-PERFORMANCE-v1.0-PHYSICAL-DESIGN-REGISTER.md

## 1. Purpose and readiness
This document consolidates the approved EPM entity inventory, confirmed logical field names, physical type rules, typed FK dependencies, lifecycle constraints, and implementation blockers. It does not invent missing columns or silently treat a logical name as an approved physical column. Missing nullability, defaults, exact actor-column names, audit-column coverage, and uniqueness/index rules remain explicit DDL confirmation items.

The EPM module has 16 approved core entities. Supporting structures do not increase that count. No EPM table currently exists in the inspected live schema.

## 2. Approved physical conventions
| Concern | Approved rule |
|---|---|
| Primary keys | UUID, normally gen_random_uuid() |
| Foreign keys | UUID; historical relationships ON DELETE RESTRICT |
| Timestamps / dates | TIMESTAMPTZ / DATE |
| Measurement values, targets, snapshots | NUMERIC(18,6), preserve source precision |
| Weighted/final member scores | NUMERIC(5,2), round once at calculation/storage boundary |
| Criterion score | INTEGER, CHECK 1..10 |
| Weights | NUMERIC(5,2), range 0..100; completed total exactly 100.00 |
| Sample size | INTEGER, if present >= 0 |
| Human actor identity | trhub.user_accounts(id) |
| Business Member identity | trhub.members(id) |
| Deletion | No hard deletion of EPM history; lifecycle/archive/correction workflows only |

Audit fields must be finalized per table. Do not blindly apply identical created/updated/archived actor nullability to every entity; bootstrap/system-originated writes need explicit handling.

## 3. Core entity dictionary
All entities have an approved logical id field and UUID primary-key convention. The fields below preserve the approved logical inventory. Physical snake_case table names are candidates pending confirmation against the original naming standard.

| # | Entity / candidate table | Approved logical fields | Confirmed mapping and open items |
|---:|---|---|---|
| 1 | MEMBER_EVALUATION_CRITERIA / member_evaluation_criteria | id, criterion_name, description, weight_percentage, display_order, is_active | weight_percentage NUMERIC(5,2), 0..100; is_active BOOLEAN; no status column. Confirm uniqueness/scope rules. |
| 2 | MEMBER_EVALUATION_PERIODS / member_evaluation_periods | id, period_year, period_month, start_date, end_date, submission_deadline, status | start/end DATE; one period per year/month; period lifecycle table-specific. Confirm year/month checks and date/deadline nullability. |
| 3 | MEMBER_PERFORMANCE_EVALUATIONS / member_performance_evaluations | id, member_id, period_id, evaluator, status, comments, final_score, approved_at | member_id -> members; period_id -> member_evaluation_periods; evaluator -> user_accounts; final_score NUMERIC(5,2); one per member/period. Final evaluator column name needs mapping. |
| 4 | MEMBER_EVALUATION_SCORES / member_evaluation_scores | id, evaluation_id, criterion_id, score, weighted_score, applied_weight, notes | evaluation/criterion FKs; score INTEGER 1..10; weighted_score and applied_weight NUMERIC(5,2); parent evaluation controls editability. |
| 5 | MEMBER_EVALUATION_WEIGHTS / member_evaluation_weights | id, evaluation_id, criterion_id, weight_snapshot | evaluation/criterion FKs; weight_snapshot NUMERIC(5,2), 0..100; completed total exactly 100.00 at transaction boundary. |
| 6 | COMMITTEE_PERFORMANCE_INDICATORS / committee_performance_indicators | id, indicator_name, definition, unit, source, calculation_method, frequency, target, status | target NUMERIC(18,6); unit references measurement_units; lifecycle approved. Confirm unit FK column and optionality. |
| 7 | COMMITTEE_KPI_MEASUREMENTS / committee_kpi_measurements | id, indicator_id, period_id, actual_value, target_snapshot, source_ref, recorded_by, measured_at | actual/target snapshot NUMERIC(18,6); period_id -> member_evaluation_periods; recorded_by -> user_accounts. Confirm source_ref and indicator/period uniqueness/revision strategy. |
| 8 | COMMITTEE_PERFORMANCE_REVIEWS / committee_performance_reviews | id, period_id, summary, challenges, recommendations, prepared_by, status, approved_by | period_id -> member_evaluation_periods; preparer/approver -> user_accounts; default self-approval denied; publication separate. |
| 9 | PROJECT_EVALUATIONS / project_evaluations | id, project_id, evaluator, quality, goal_achievement, schedule_performance, outcomes, recommendations, status | project_id -> trhub.projects(id), UUID RESTRICT; evaluator -> user_accounts. Exact rating scales/types not present; do not assume 1–10. |
| 10 | PROGRAM_EVALUATIONS / program_evaluations | id, program_id, evaluator, trainer_quality, content_quality, delivery_quality, outcomes, recommendations, status | program_id -> trhub.training_programs(id), UUID RESTRICT; evaluator -> user_accounts. Exact rating scales/types need source confirmation. |
| 11 | IMPACT_MEASUREMENT_PLANS / impact_measurement_plans | id, methodology, baseline, followup_schedule, status, owner | owner -> owner_member_id UUID NOT NULL -> members(id); baseline/followup_schedule not JSON: use typed baseline rows and multiple follow-up rows; at least one project/program link at commit. |
| 12 | IMPACT_INDICATORS / impact_indicators | id, plan_id, name, definition, unit, target | plan_id -> impact_measurement_plans; target NUMERIC(18,6); unit -> measurement_units; same-plan integrity for baselines/measurements. |
| 13 | IMPACT_MEASUREMENTS / impact_measurements | id, indicator_id, actual_value, measured_at, source, sample_size, evidence_document_id | actual_value NUMERIC(18,6); sample_size INTEGER >= 0; evidence_document_id -> trhub.documents(id), nullable UUID RESTRICT. |
| 14 | IMPACT_FOLLOW_UPS / impact_follow_ups | id, plan_id, planned_at, owner, findings, status, completed_at | owner -> owner_member_id UUID NOT NULL -> members(id); multiple rows per plan; planned/completed timestamps TIMESTAMPTZ; Overdue derived only. |
| 15 | ANNUAL_PERFORMANCE_REVIEWS / annual_performance_reviews | id, year, summary, achievements, challenges, plan_achievement, recommendations, status | Lifecycle approved. Confirm year type/range, preparer/approver/publisher actor fields, publication timestamp, safe projection. |
| 16 | PERFORMANCE_RECOMMENDATIONS / performance_recommendations | id, source_type, source_id, recommendation, assigned_member_id, status, due_date, linked_task_id | Replace polymorphic source pair with five typed source FKs below; assigned_member_id -> members; linked_task_id -> trhub.tasks(id), nullable UUID RESTRICT; due_date DATE. |

## 4. Supporting structures
| Supporting table | Key fields / relationships | Approved integrity |
|---|---|---|
| impact_baseline_measurements | id, plan_id, indicator_id, baseline_value NUMERIC(18,6), measured_at TIMESTAMPTZ, source, optional sample_size, optional evidence_document_id | UNIQUE(plan_id, indicator_id); indicator belongs to same plan; evidence -> documents RESTRICT; no silent overwrite. |
| impact_plan_project_links | id, plan_id, project_id | UNIQUE(plan_id, project_id); project -> projects RESTRICT. |
| impact_plan_program_links | id, plan_id, program_id | UNIQUE(plan_id, program_id); program -> training_programs RESTRICT. |
| measurement_units | stable code, Arabic/English names, optional symbol, active state, audit fields | COUNT, PERCENTAGE, HOURS, DAYS, EGP, SCORE, OTHER; OTHER requires custom label; Super Admin manages; deactivate rather than delete. |
| epm_record_history | exactly one of 17 typed subject FKs; event, status metadata, actor_kind, actor_user_id, timestamp, reason, safe metadata, optional version FK | Append-only; actor_kind User/System/Service; User requires account FK, System/Service requires NULL actor_user_id. |
| epm_record_versions | exactly one of 17 typed subject FKs; version_chain_id, version_number, schema version, JSONB snapshot, SHA-256 hash, reason, creator account, timestamp | Unique chain/version; immutable snapshot; deterministic server-computed hash. |
| epm_correction_links | prior/replacement version FKs, correction kind, reason, creator, optional applied actor/time/event | Same chain/family, increasing version, no cycles/branching; atomic application after replacement approval/verification. |
| epm_evaluation_version_details | normalized criterion/weight/score rows for evaluation version | FK to record version; preserves normalized scoring snapshot; weight total 100.00. |

### 4.1 Typed recommendation sources
Exactly one nullable UUID FK must be populated; each uses ON DELETE RESTRICT and a partial index:
- source_member_evaluation_id -> member_performance_evaluations(id), source must be Closed.
- source_committee_review_id -> committee_performance_reviews(id), source must be Approved.
- source_project_evaluation_id -> project_evaluations(id), source must be Approved.
- source_program_evaluation_id -> program_evaluations(id), source must be Approved.
- source_annual_review_id -> annual_performance_reviews(id), source must be Approved or Published.

No writable source_type/source_id polymorphic pair remains in physical implementation. Source FK is immutable after creation. A source link grants no access to the source.

### 4.2 Typed subject set for history/version rows
Exactly one real typed FK per history/version row, covering 17 subjects: MEMBER_EVALUATION_PERIODS, MEMBER_PERFORMANCE_EVALUATIONS, MEMBER_EVALUATION_CRITERIA, MEMBER_EVALUATION_SCORES, MEMBER_EVALUATION_WEIGHTS, COMMITTEE_PERFORMANCE_INDICATORS, COMMITTEE_KPI_MEASUREMENTS, COMMITTEE_PERFORMANCE_REVIEWS, PROJECT_EVALUATIONS, PROGRAM_EVALUATIONS, IMPACT_MEASUREMENT_PLANS, IMPACT_INDICATORS, IMPACT_BASELINE_MEASUREMENTS, IMPACT_MEASUREMENTS, IMPACT_FOLLOW_UPS, ANNUAL_PERFORMANCE_REVIEWS, PERFORMANCE_RECOMMENDATIONS. No unconstrained entity_type + entity_id.

## 5. Lifecycle constraints
| Entity | Persisted states / special rule |
|---|---|
| MEMBER_EVALUATION_PERIODS | Scheduled, Open, Closed, Cancelled, Archived; Scheduled->Open/Cancelled; Open->Closed; Closed/Cancelled->Archived; one per year/month. |
| MEMBER_PERFORMANCE_EVALUATIONS | Open, In_Progress, Closed, Reopened; Closed->Reopened only through authorized reasoned version workflow; safe member result only after release. |
| MEMBER_EVALUATION_CRITERIA | Existing is_active boolean only; no status column. |
| MEMBER_EVALUATION_SCORES / WEIGHTS | Inherit parent evaluation; Closed parent freezes score/weight/snapshots. |
| COMMITTEE_PERFORMANCE_INDICATORS | Draft, Active, Inactive, Archived; activation requires complete definition/unit/source/calculation/frequency/target. |
| COMMITTEE_KPI_MEASUREMENTS | Draft, Submitted, Needs_Correction, Verified, Rejected, Superseded; recorder cannot verify own; only verified current counts. |
| COMMITTEE_PERFORMANCE_REVIEWS | Draft, Submitted, Needs_Correction, Approved, Rejected, Archived; preparer/approver separated; publication separate. |
| PROJECT_EVALUATIONS | Draft, Submitted, Needs_Correction, Approved, Rejected, Superseded; approved immutable; linked replacement before superseding. |
| PROGRAM_EVALUATIONS | Same labels independently enforced; enrollment/trainer/attendance does not grant evaluation access. |
| IMPACT_MEASUREMENT_PLANS | Draft, Under_Review, Approved, Active, On_Hold, Completed, Cancelled, Archived; Completed/Cancelled terminal except archive. |
| IMPACT_INDICATORS | Draft, Active, Inactive, Archived; parent plan Approved/Active before activation; no silent unit/meaning change. |
| IMPACT_MEASUREMENTS | Draft, Submitted, Needs_Correction, Verified, Rejected, Superseded; recorder cannot verify own; only Verified current counts. |
| IMPACT_FOLLOW_UPS | Scheduled, In_Progress, Completed, Cancelled; Overdue derived when planned_at < now and state not terminal. |
| ANNUAL_PERFORMANCE_REVIEWS | Draft, In_Progress, Submitted, Needs_Correction, Approved, Published, Archived; safe summary only after Published. |
| PERFORMANCE_RECOMMENDATIONS | Draft, Open, In_Progress, Blocked, Completed, Cancelled, Archived; Overdue derived; Member progress through narrow assigned-record workflow. |

Exact transition edges, reasons, actor/time rules, and terminal behavior remain authoritative in sections 13–16 of the EPM physical-design register.

## 6. Cross-module dependency graph
| EPM source | Parent dependency | Required order |
|---|---|---|
| Member evaluations | IAM members/user_accounts; EPM periods | IAM -> periods -> evaluations |
| Member scores/weights | EPM evaluations and criteria | criteria + evaluations -> scores/weights |
| Committee indicators | EPM measurement_units | units -> indicators |
| KPI measurements | indicators, member_evaluation_periods, user_accounts | periods + units + indicators -> measurements |
| Committee reviews | member_evaluation_periods, user_accounts | periods -> reviews |
| Project evaluations | Planning projects, user_accounts | projects -> project evaluations |
| Program evaluations | Training training_programs, user_accounts | training_programs -> program evaluations |
| Impact plans | members, projects, training_programs, two typed link tables | parents -> plan/link transaction invariant |
| Impact indicators | impact plans, measurement_units | plans + units -> indicators |
| Baseline measurements | plans, indicators, Documents documents | parents -> baseline rows |
| Impact measurements | indicators, Documents documents, user_accounts | indicators + documents -> measurements |
| Impact follow-ups | impact plans, members, user_accounts | plans + members -> follow-ups |
| Annual reviews | finalized EPM evaluations/reviews and user_accounts | source modules -> annual review |
| Recommendations | five eligible source tables, Planning tasks, members/user_accounts | source tables + tasks -> recommendations |
| History/versions | 17 EPM subject tables, user_accounts | subject tables -> history/version |
| Correction links | versions, history, user_accounts | versions + history -> correction links |
| Evaluation version details | versions and evaluation scoring data | versions -> normalized details |

### 6.1 Parent-first module order
1. IAM baseline (members, user_accounts) — exists live.
2. Planning & Projects (projects, tasks) — absent from inspected live schema.
3. Training Management (training_programs) — absent from inspected live schema.
4. Documents Management (documents) — absent from inspected live schema.
5. EPM core and support tables — absent from inspected live schema.

This order covers known EPM references only. Final migration ordering requires the complete nine-module FK graph.

## 7. Integrity and index requirements
- Unique one period per year/month.
- Unique one member evaluation per member/period.
- Weight range 0..100 and completed weight sum exactly 100.00 at transaction boundary.
- Criterion score 1..10; sample_size non-negative where present.
- Exactly-one typed recommendation source CHECK; partial index for each source FK.
- One baseline per plan/indicator; enforce same-plan indicator integrity.
- Unique plan/project and plan/program link pairs.
- Deferred initially-deferred constraint triggers enforce at least one valid project/program link at commit; serialize per plan to prevent concurrent final-link removal.
- Unique version_chain_id/version_number; exactly one typed subject per history/version row.
- Correction links enforce same chain/family, increasing version, no cycles/branching, and atomic application.
- Index FK columns appropriately; verify coverage against generated DDL.
- Append-only history/version rows reject client UPDATE/DELETE.

## 8. Authorization and privacy dependencies
- FK existence is integrity only, never an access grant.
- Validate source and target committee scope independently.
- Human actor IDs are server-derived from verified session -> user_accounts; client cannot forge them.
- Member subject/owner/assignee IDs are business identity, not actor identity.
- Project membership, task assignment, training enrollment/attendance, document linkage, or survey participation do not grant EPM access.
- Recorder/submitter cannot verify own measurements; preparer cannot approve own reviews by default.
- Member-safe results are exposed only through approved safe projections after release/publication; private comments, drafts, scores, evidence, and audit metadata remain restricted.
- RLS and trusted workflows enforce record, field, workflow, and committee scope. Do not grant client access directly to internal history/version/helper tables.

## 9. Open physical-design items
| Item | Required action |
|---|---|
| Table naming | Confirm snake_case convention against original source/migration provenance. |
| Nullability/defaults | Complete every column's nullability/default before DDL. |
| Actor column names | Produce final per-entity actor-column matrix; FK targets are approved but semantic field names need explicit mapping. |
| Audit columns | Define required/nullable created/updated/archived actors per table, including bootstrap behavior. |
| Project/program evaluation scales | Recover exact rating types/scales; do not assume 1–10. |
| KPI uniqueness/revisions | Confirm one-per-indicator/period versus multiple versioned measurements. |
| Correction lineage | Map replacement/version columns for KPI and impact measurement records. |
| Annual review inputs | Confirm source selection, scope, and privacy-safe aggregation. |
| Parent DDL | Projects/tasks/training_programs/documents are not yet present live; complete their dictionaries first. |
| Tests | EPM-001–EPM-262 are acceptance criteria only; build isolated DB and execute tests before migration. |

## 10. Readiness decision
EPM is NOT READY for migration generation/application. Logical entities and major physical/workflow decisions are documented sufficiently for dependency planning, but parent module DDL, full per-column nullability/defaults, final actor/audit matrix, migration provenance, and executable local tests remain incomplete. The original EPM physical-design register remains authoritative for full transition edges and approved detailed decisions.

Documentation only. No SQL migration, Supabase DDL, RLS policy, grant, helper, Auth setting, user, or data was changed.