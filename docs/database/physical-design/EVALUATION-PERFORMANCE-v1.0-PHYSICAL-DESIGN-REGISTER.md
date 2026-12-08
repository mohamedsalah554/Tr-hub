# Evaluation & Performance Management — Physical Database Design Register v0.1

**Status:** Physical-design working draft. Not a migration. Not approved for execution.  
**Logical baseline:** Evaluation & Performance Management v1.0 (16 core entities).  
**Database target:** PostgreSQL 17.12, schema `trhub`.  
**Safety:** This document was committed to GitHub only. It does not alter Supabase schema, policies, grants, users, Auth, or data.

## 1. Verified database baseline

A read-only inspection of the connected Supabase project confirms:
- PostgreSQL 17.12.
- Existing application schema: `trhub`.
- 13 existing tables, all within Identity & Access Management.
- No Evaluation & Performance tables exist yet.
- The existing IAM model uses UUID primary keys and actor references to `trhub.user_accounts(id)`; member relationships point to `trhub.members(id)`.
- Existing tables have RLS enabled. No module-level client grants/policies should be assumed.

## 2. Approved logical entities and field inventory

The following field names are preserved from the approved logical design. Standard audit fields (`created_at/by`, `updated_at/by`, and where applicable `archived_at/by`) are inherited from the database standards and must be added consistently during final DDL review.

| # | Logical entity | Core fields from approved design |
|---:|---|---|
| 1 | MEMBER_EVALUATION_CRITERIA | id, criterion_name, description, weight_percentage, display_order, is_active |
| 2 | MEMBER_EVALUATION_PERIODS | id, period_year, period_month, start_date, end_date, submission_deadline, status |
| 3 | MEMBER_PERFORMANCE_EVALUATIONS | id, member_id, period_id, evaluator, status, comments, final_score, approved_at |
| 4 | MEMBER_EVALUATION_SCORES | id, evaluation_id, criterion_id, score, weighted_score, applied_weight, notes |
| 5 | MEMBER_EVALUATION_WEIGHTS | id, evaluation_id, criterion_id, weight_snapshot |
| 6 | COMMITTEE_PERFORMANCE_INDICATORS | id, indicator_name, definition, unit, source, calculation_method, frequency, target, status |
| 7 | COMMITTEE_KPI_MEASUREMENTS | id, indicator_id, period_id, actual_value, target_snapshot, source_ref, recorded_by, measured_at |
| 8 | COMMITTEE_PERFORMANCE_REVIEWS | id, period_id, summary, challenges, recommendations, prepared_by, status, approved_by |
| 9 | PROJECT_EVALUATIONS | id, project_id, evaluator, quality, goal_achievement, schedule_performance, outcomes, recommendations, status |
| 10 | PROGRAM_EVALUATIONS | id, program_id, evaluator, trainer_quality, content_quality, delivery_quality, outcomes, recommendations, status |
| 11 | IMPACT_MEASUREMENT_PLANS | id, methodology, baseline, followup_schedule, status, owner |
| 12 | IMPACT_INDICATORS | id, plan_id, name, definition, unit, target |
| 13 | IMPACT_MEASUREMENTS | id, indicator_id, actual_value, measured_at, source, sample_size, evidence_document_id |
| 14 | IMPACT_FOLLOW_UPS | id, plan_id, planned_at, owner, findings, status, completed_at |
| 15 | ANNUAL_PERFORMANCE_REVIEWS | id, year, summary, achievements, challenges, plan_achievement, recommendations, status |
| 16 | PERFORMANCE_RECOMMENDATIONS | id, source_type, source_id, recommendation, assigned_member_id, status, due_date, linked_task_id |

## 3. Required typed relationship entities

The approved Master Database Design v1.0 explicitly allows one impact plan to cover a project, a program, or both. Therefore implement these two supporting relationship tables (they do not change the count of 16 core EPM entities):

### IMPACT_PLAN_PROJECT_LINKS
- id UUID PK
- plan_id UUID FK to the EPM impact plan
- project_id UUID FK to the Planning & Projects project
- UNIQUE(plan_id, project_id)
- RLS independently validates the impact plan and project scope.

### IMPACT_PLAN_PROGRAM_LINKS
- id UUID PK
- plan_id UUID FK to the EPM impact plan
- program_id UUID FK to Training Management program
- UNIQUE(plan_id, program_id)
- RLS independently validates the impact plan and program scope.

A plan may have project links only, program links only, or both. A plan with no linked project/program is invalid. Enforce the cross-table minimum-one-link invariant transactionally (for example, a deferred constraint trigger or a trusted write RPC). Do not model this as one polymorphic FK or as a CHECK that cannot inspect another table.

## 4. Preliminary type mapping (subject to field-level confirmation)

Use the approved database-wide conventions:
- Primary keys and relational FKs: UUID; PK default `gen_random_uuid()`.
- Timestamps: TIMESTAMPTZ stored in UTC.
- Calendar dates: DATE.
- Member evaluation `score`: INTEGER with CHECK 1..10.
- `weight_percentage`, `applied_weight`, `weight_snapshot`: NUMERIC(5,2), range 0..100.
- `weighted_score` and `final_score`: NUMERIC(5,2), two decimal places. Scores are rounded once at the final calculation/storage boundary using PostgreSQL NUMERIC rounding (for non-negative scores, half away from zero); retain the underlying criterion scores and applied-weight snapshots so the result is reproducible.
- `sample_size`: INTEGER, non-negative.
- Free text: TEXT.
- Lifecycle `status`: TEXT + CHECK constraints after exact allowed labels/transitions are approved; do not create arbitrary status values.
- Committee KPI and impact measurement values/targets (`target`, `target_snapshot`, `actual_value`, and numeric `baseline` values once baseline is typed): `NUMERIC(18,6)`. The corresponding `unit` field defines the interpretation (e.g., count, percentage, hours); do not convert or round source measurements on insert. Preserve the submitted source precision and round only for display/reporting.
- `COMMITTEE_KPI_MEASUREMENTS.period_id` and `COMMITTEE_PERFORMANCE_REVIEWS.period_id`: UUID FK to `MEMBER_EVALUATION_PERIODS(id)` with `ON DELETE RESTRICT`; add indexes and validate one record per indicator/period where the approved workflow requires it. This shared monthly-period relationship is approved.
- `followup_schedule` and `baseline`: representation is unresolved; choose typed date/measurement fields or JSONB only after the intended shape is approved.

## 5. Actor and ownership FK mapping

Proposed physical mapping consistent with the existing IAM model; confirm in the final data dictionary before DDL:
- `evaluator`, `prepared_by`, `approved_by`, `recorded_by`, and audit actor columns -> `trhub.user_accounts(id)`.
- `member_id` and `assigned_member_id` -> `trhub.members(id)`.
- `owner` on impact plans/follow-ups -> likely `trhub.members(id)`; confirm the logical owner semantics before naming the physical FK column.
- `project_id` -> Planning & Projects projects table.
- `program_id` -> Training Management programs table.
- `evidence_document_id` -> Documents Management documents table.
- `linked_task_id` -> Planning & Projects tasks table.

All parent module tables must exist before the EPM migration that references them. Use `ON DELETE RESTRICT` for historical relationships; no cascading deletion of evaluation history.

## 6. Lifecycle values confirmed vs unresolved

Confirmed from prior approved discussion for `MEMBER_PERFORMANCE_EVALUATIONS.status`:
- `Open`
- `In_Progress`
- `Closed`
- `Reopened`

Do not copy these labels to the period, KPI, review, project/program evaluation, impact-plan/follow-up, annual-review, or recommendation tables. Their exact lifecycle labels and transition rules remain to be confirmed from their approved workflow definitions.

## 7. Physical design blockers before executable DDL

1. Exact status labels and valid transitions for all workflows except the confirmed member-evaluation status values above.
2. Confirm the shared-period semantics at workflow level (KPI measurement and committee review cadence must align to the canonical monthly `MEMBER_EVALUATION_PERIODS` record); the physical FK choice itself is approved.
3. Confirm allowed unit vocabulary and whether each KPI/impact indicator represents a count, percentage, duration, or another measure. Numeric storage is approved as `NUMERIC(18,6)`; weighted/final scores are `NUMERIC(5,2)`.
4. Typed source targets and allowed source kinds for `PERFORMANCE_RECOMMENDATIONS`; the logical `source_type/source_id` pair must not become an unconstrained polymorphic FK.
5. Confirm owner semantics for impact plans and follow-ups.
6. Confirm exact FK names/target table names for Planning & Projects, Training Management, and Documents Management against their final physical schemas.
7. Define and test the transactional invariant that every impact plan has at least one typed project/program link.
8. Define immutable history/correction storage for KPI and impact measurements and member evaluation reopen/version events.

## 8. Build order and security gates

1. Finalize this field-level dictionary (type, nullability, default, PK/FK/UNIQUE/CHECK, indexes).
2. Confirm `MEMBER_EVALUATION_PERIODS` is created before KPI measurements and committee reviews; both use `period_id` FK to that canonical monthly period table.
3. Confirm dependency tables exist or are included earlier in the ordered migration chain.
4. Generate DDL in a Supabase CLI-created migration; do not hand-invent migration filenames.
5. Enable RLS on every EPM table, including the two typed impact-plan link tables.
6. Keep the `trhub` schema ungranted to client roles until policies and safe projections are reviewed; do not assume schema exposure.
7. Implement safe member-result and published-aggregate projections without exposing private comments, drafts, raw evidence, or audit metadata. Use `security_invoker = true` for any client-readable view where supported.
8. Add transactional constraints/triggers for 100% completed evaluation weights, one evaluation per member/period, one period per year/month, impact-plan minimum-one-link, and append-only corrections.
9. Run positive and negative authorization tests plus constraint tests on a local database or isolated Supabase branch.
10. Run Supabase security/performance issues checks and inspect migration diff.
11. Obtain explicit approval before applying any migration to a shared/live Supabase environment.

## 9. Supabase platform notes

The connected project is PostgreSQL 17.12. Current Supabase changelog notes that new tables are no longer automatically exposed to Data/GraphQL APIs; do not rely on implicit exposure. Explicitly review schema exposure and grants as a separate step. This EPM design keeps direct client grants closed until RLS and safe projections are ready.


## 10. Approved ownership FK decision — 2026-12-08
- User approved that the owner of both impact measurement plans and impact follow-ups is a committee Member, not a user account.
- Preserve the approved logical field name `owner`; map it physically to `owner_member_id UUID NOT NULL` referencing `trhub.members(id)` with `ON DELETE RESTRICT` in both `IMPACT_MEASUREMENT_PLANS` and `IMPACT_FOLLOW_UPS`. Document this logical-to-physical naming map in the final data dictionary.
- The owning Member relationship identifies operational responsibility only; it grants no additional read/write permissions by itself. RLS must independently enforce role, committee scope, record scope, workflow, and any delegated permission.
- This is a documentation/physical-design decision only. No migration or live Supabase change was made.


## 11. Approved measurement-unit catalog decision — 2026-12-08
- User approved the initial unit vocabulary for KPI and impact indicators: `COUNT` (عدد), `PERCENTAGE` (نسبة مئوية), `HOURS` (ساعات), `DAYS` (أيام), `EGP` (جنيه مصري), `SCORE` (درجة), and `OTHER` (أخرى, with a required custom unit label).
- Future units may be added through system settings. Physical design: create a supporting lookup/catalog table `MEASUREMENT_UNITS` (not an additional core EPM entity) with stable unique code, Arabic/English display names, optional symbol, active state, and standard audit fields. Seed the approved initial vocabulary. Indicator rows reference the catalog by FK; for `OTHER`, require a non-empty custom unit label. New catalog entries are added rather than altering the meaning of existing codes.
- Only Super Admin may create, edit, activate, or deactivate measurement units through system settings. System Admin and Deputy Admin may read the catalog for operational use but cannot change global settings. Do not hard-delete a unit referenced by an indicator or historical measurement; deactivation preserves history.
- Keep numeric storage at the already approved `NUMERIC(18,6)`; a unit defines interpretation, not a conversion or rounding rule. Do not silently convert values when a unit is changed. Unit changes on an existing indicator must be blocked after measurements exist, or handled through an explicit audited version/change workflow.
- This is a physical-design/documentation decision only. No migration or live Supabase change was made.


## 12. Approved baseline and follow-up physical representation — 2026-12-08
- User approved a typed baseline measurement per impact indicator and independent follow-up records rather than storing a schedule as JSON.

### Supporting table: IMPACT_BASELINE_MEASUREMENTS
This is a supporting EPM table, not an additional core logical entity.
- `id UUID PK`
- `plan_id UUID NOT NULL` -> `IMPACT_MEASUREMENT_PLANS(id)`
- `indicator_id UUID NOT NULL` -> an `IMPACT_INDICATORS` row belonging to the same plan; enforce with a composite FK (recommended unique key `IMPACT_INDICATORS(id, plan_id)`) or an equivalent trusted transactional constraint.
- `baseline_value NUMERIC(18,6) NOT NULL`
- `measured_at TIMESTAMPTZ NOT NULL`
- `source TEXT NOT NULL`
- `sample_size INTEGER NULL CHECK (sample_size IS NULL OR sample_size >= 0)`
- `evidence_document_id UUID NULL` -> Documents Management document table once its final physical name is approved.
- `UNIQUE(plan_id, indicator_id)`: one current baseline record per impact indicator within its plan. Corrections/version history remains subject to the separate immutable-history design gate; do not silently overwrite a baseline.
- Apply the approved EPM audit fields and RLS. Baseline values use the already approved NUMERIC(18,6) precision and the indicator's measurement unit; no implicit conversion.

### Follow-up schedule representation
- Do not store `followup_schedule` as JSON/JSONB. Treat the logical schedule as the collection of independent rows in the already-approved core `IMPACT_FOLLOW_UPS` table.
- Each row represents one follow-up occurrence and uses `planned_at`, `owner_member_id`, `findings`, `status`, and `completed_at` plus standard audit fields. One plan may have multiple follow-ups; no single-row-per-plan constraint.
- Each follow-up is independently authorized. Being the named owner does not by itself grant access or bypass role/permission, committee, record, field, or workflow checks.
- This decision adds one supporting table only; it does not change the approved count of 16 core EPM logical entities. Documentation/design only; no migration or live Supabase change was made.


## 13. Approved Impact Measurement Plan lifecycle — 2026-12-08
- User approved the following exact status labels for `IMPACT_MEASUREMENT_PLANS` only: `Draft`, `Under_Review`, `Approved`, `Active`, `On_Hold`, `Completed`, `Cancelled`, `Archived`.
- Allowed transitions:
  - `Draft -> Under_Review`.
  - `Under_Review -> Draft` (returned for revision) or `Approved`.
  - `Approved -> Active` or `Cancelled`.
  - `Active -> On_Hold`, `Completed`, or `Cancelled`.
  - `On_Hold -> Active` or `Cancelled`.
  - `Completed -> Archived`.
  - `Cancelled -> Archived`.
- No other transitions are permitted. In particular, `Completed` and `Cancelled` are terminal except for archival; reopening/restarting them is not a direct status update and would require a separately designed, authorized, audited administrative workflow.
- Every status change must be performed through the trusted workflow, record actor and timestamp, and retain status history. A reason is required for return from review, hold, cancellation, and any exceptional administrative action. Approval/activation/cancellation must validate the actor's explicit permission and committee scope.
- No hard deletion. Archival preserves the plan and all related measurements, baselines, follow-ups, links, and audit history.
- This lifecycle applies only to `IMPACT_MEASUREMENT_PLANS`. It does not define or imply statuses for `IMPACT_FOLLOW_UPS`, indicators, measurements, or other EPM workflows.
- Documentation/physical-design decision only; no migration or live Supabase change was made.


## 14. Approved Impact Follow-up lifecycle — 2026-12-08
- User approved the follow-up lifecycle vocabulary: `Scheduled`, `In_Progress`, `Completed`, `Overdue`, `Cancelled`.
- `Overdue` is a derived/display state, not a manually assignable persisted lifecycle value. It is shown when `planned_at < current_timestamp` and the persisted follow-up state is neither `Completed` nor `Cancelled`. The authoritative persisted states are therefore `Scheduled`, `In_Progress`, `Completed`, and `Cancelled`; a trusted view/projection derives `Overdue`.
- Allowed transitions:
  - `Scheduled -> In_Progress` or `Cancelled`.
  - `In_Progress -> Completed` or `Cancelled`.
  - When a scheduled/in-progress occurrence becomes overdue, it remains Overdue in the derived projection until it is completed or cancelled. Resuming work records progress but does not erase the missed planned date or clear Overdue. A user cannot manually set or clear Overdue.
  - From the derived Overdue presentation, the occurrence may receive progress updates and may be completed or cancelled. A previously Scheduled occurrence may be started by changing its persisted state to `In_Progress`, but it remains displayed as Overdue until it reaches a terminal state.
- `Completed` and `Cancelled` are terminal. No direct reopening; any exceptional correction must use a separately designed, authorized, audited correction workflow and preserve the prior version.
- Every persisted transition is performed through trusted workflow validation and records actor/time. Cancellation requires a reason. Completion requires the applicable findings/completion data. No hard delete; preserve all follow-up history.
- Owner designation does not grant access. The assigned owner may submit permitted progress only through the explicitly authorized follow-up workflow and own-record scope; all other access requires independent EPM permission and record scope.
- This lifecycle applies only to `IMPACT_FOLLOW_UPS`; do not reuse the Impact Measurement Plan status labels.
- Documentation/physical-design decision only; no migration or live Supabase change was made.


## 15. Approved Impact Measurement lifecycle — 2026-12-08
- User approved the exact lifecycle labels for `IMPACT_MEASUREMENTS`: `Draft`, `Submitted`, `Needs_Correction`, `Verified`, `Rejected`, and `Superseded`.
- Allowed transitions:
  - `Draft -> Submitted`.
  - `Submitted -> Needs_Correction`, `Verified`, or `Rejected`.
  - `Needs_Correction -> Submitted` after the required corrections are made.
  - `Verified -> Superseded` only when a replacement measurement has completed review and is verified.
  - `Rejected` and `Superseded` are terminal. A rejected measurement is not reopened; a new submission must be created as a new measurement record.
- Verification must be performed by an authorized reviewer other than the user who recorded/submitted that measurement. Enforce separation of duties in the trusted workflow and RLS; a client-supplied actor or status is never authoritative.
- Only `Verified` measurements are eligible as confirmed actual results in impact reports and calculations. Draft, Submitted, Needs_Correction, Rejected, and Superseded records must not be counted as current verified results.
- Corrections to an unverified record may be made only through the authorized correction workflow; retain submission/review history and require a reason when returning a record for correction. A correction to an already Verified measurement must create a new measurement record linked to the prior record. The prior Verified value remains current until the replacement is Verified; at that point the prior record transitions to Superseded and the replacement becomes the current verified value. Do not silently overwrite a verified value or supersede it before the replacement is approved.
- Preserve the submitted `actual_value NUMERIC(18,6)`, unit context, `measured_at`, source, non-negative `sample_size`, and optional evidence document reference. Preserve source precision; round only for display/reporting. Validate the measurement's indicator/unit compatibility and evidence/document scope.
- Every submission, correction request, verification, rejection, and supersession must append actor/time/reason history. Rejection requires a reason; Needs_Correction requires reviewer instructions/reason; supersession must reference the verified replacement record. No hard delete.
- This lifecycle applies only to `IMPACT_MEASUREMENTS`; it does not define statuses for impact plans, indicators, follow-ups, or other EPM workflows.
- Documentation/physical-design decision only; no migration or live Supabase change was made.
