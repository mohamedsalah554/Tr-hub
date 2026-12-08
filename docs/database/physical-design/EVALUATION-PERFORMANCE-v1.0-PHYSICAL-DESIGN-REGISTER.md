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

Do not copy these labels to the period, KPI, review, project/program evaluation, impact-plan/follow-up, annual-review, or recommendation tables. All remaining lifecycle labels and transition rules were approved in the consolidated decision dated 2026-12-08; see section 16. These labels are table-specific and must not be generalized across EPM workflows.

## 7. Physical design blockers before executable DDL

1. CLOSED (2026-12-08): exact lifecycle labels and valid transitions for all EPM workflows are approved in section 16; member-evaluation labels remain the previously confirmed four values.
2. CLOSED: KPI measurements and committee reviews use the canonical monthly `MEMBER_EVALUATION_PERIODS` record through `period_id`.
3. CLOSED: measurement-unit catalog vocabulary and numeric precision are approved; see sections 4 and 11.
4. OPEN: typed source targets and allowed source kinds for `PERFORMANCE_RECOMMENDATIONS`; the logical `source_type/source_id` pair must not become an unconstrained polymorphic FK.
5. CLOSED: impact plan and follow-up owner is a Member mapped to `owner_member_id`; see section 10.
6. OPEN: confirm exact FK names/target table names for Planning & Projects, Training Management, and Documents Management against their final physical schemas.
7. OPEN: implement and test the transactional invariant that every impact plan has at least one typed project/program link.
8. OPEN: define immutable history/correction storage for KPI and impact measurements, project/program evaluation replacements, and member evaluation reopen/version events.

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


## 16. Approved remaining EPM workflow lifecycles — consolidated decision (2026-12-08)
The user authorized one consolidated lifecycle review and approved proceeding with the complete recommended set. The following definitions close the remaining EPM status/transition vocabulary gaps. Each lifecycle is specific to its named table; similar labels do not make workflows interchangeable.

### 16.1 MEMBER_EVALUATION_PERIODS
Persisted states: `Scheduled`, `Open`, `Closed`, `Cancelled`, `Archived`.
- Allowed transitions: `Scheduled -> Open` or `Cancelled`; `Open -> Closed`; `Closed -> Archived`; `Cancelled -> Archived`.
- Period opening/closing is performed only by Super Admin, or System Admin with exact active delegation, or Deputy Admin with explicit period-management permission. Members have no period-management rights.
- Opening requires valid period dates and submission deadline. Closing requires the period end/administrative close checks. Closed/Cancelled are terminal except archival; no direct reopen. Late corrections happen through the separate member-evaluation reopen/version workflow, not by reopening the period.
- One canonical period per year/month remains enforced. No hard delete.

### 16.2 MEMBER_PERFORMANCE_EVALUATIONS
The already-confirmed persisted labels remain exactly: `Open`, `In_Progress`, `Closed`, `Reopened`.
- Allowed transitions: `Open -> In_Progress`; `In_Progress -> Closed`; `Closed -> Reopened` only through dedicated authorized reopen action with mandatory reason and immutable prior-version snapshot; `Reopened -> In_Progress`; then `In_Progress -> Closed`.
- Evaluation assignment, scoring, closure, approval, and reopening remain restricted to authorized Administration and Committee Chair; System Admin requires exact active Super Admin delegation. Deputy Admin has no default access to this sensitive workflow unless separately assigned/delegated.
- Member cannot self-evaluate or alter evaluator comments/scores. Member result is exposed only through the approved safe projection after approval/release; `Closed` alone must not be interpreted as permission to expose private comments or unreleased results.
- Reopen preserves old/new versions, actor, time, and reason. No hard delete.

### 16.3 MEMBER_EVALUATION_CRITERIA, SCORES, and WEIGHTS
- `MEMBER_EVALUATION_CRITERIA` retains its approved `is_active` boolean; do not invent a separate status column. Activation/deactivation is a controlled catalog action. Changes apply prospectively only.
- `MEMBER_EVALUATION_SCORES` and `MEMBER_EVALUATION_WEIGHTS` are dependent evaluation components, not independent lifecycle workflows. Their editability follows the parent evaluation state and its authorized workflow. Once an evaluation is Closed, applied weights, scores, criterion snapshots, and computed result are immutable; corrections require the parent evaluation's authorized Reopened version workflow. Completed weight snapshots must total exactly 100%.

### 16.4 COMMITTEE_PERFORMANCE_INDICATORS
Persisted states: `Draft`, `Active`, `Inactive`, `Archived`.
- Allowed transitions: `Draft -> Active` or `Archived`; `Active -> Inactive` or `Archived`; `Inactive -> Active` or `Archived`. `Archived` is terminal.
- Activation requires a complete definition, unit, source, calculation method, frequency, and any required target. Deactivation prevents new measurements but does not invalidate or hide historical verified measurements. Definition/unit/target changes after measurements exist require a new version; do not silently reinterpret historical values. No hard delete.

### 16.5 COMMITTEE_KPI_MEASUREMENTS
Persisted states: `Draft`, `Submitted`, `Needs_Correction`, `Verified`, `Rejected`, `Superseded`.
- Allowed transitions: `Draft -> Submitted`; `Submitted -> Needs_Correction`, `Verified`, or `Rejected`; `Needs_Correction -> Submitted`; `Verified -> Superseded` only after a linked replacement is Verified. `Rejected` and `Superseded` are terminal; a rejected attempt requires a new record.
- Recorder/submitter cannot verify their own measurement. Only Verified measurements count in confirmed KPI reporting. Preserve `target_snapshot`, period, source reference, actual value, recorder, and measured time.
- Correcting a Verified KPI measurement creates a linked new row; the old value remains current until the replacement is verified, then the old row becomes Superseded. No silent overwrite. Rejection/correction requires a reason; actor/time/history are server-controlled. No hard delete.
- This is an independently approved KPI workflow, not an automatic inheritance from IMPACT_MEASUREMENTS.

### 16.6 COMMITTEE_PERFORMANCE_REVIEWS
Persisted states: `Draft`, `Submitted`, `Needs_Correction`, `Approved`, `Rejected`, `Archived`.
- Allowed transitions: `Draft -> Submitted`; `Submitted -> Needs_Correction`, `Approved`, or `Rejected`; `Needs_Correction -> Submitted`; `Approved -> Archived`; `Rejected -> Archived`.
- Preparer and approver are separately attributed; the preparer cannot approve their own review unless a separately authorized exception is explicitly designed (default: deny self-approval). Approval/rejection requires exact authority and reason for rejection/return. Only Approved reviews may be published through a separate publication permission; archive does not imply publication.
- Rejected is terminal except archival. No hard delete; preserve monthly review history.

### 16.7 PROJECT_EVALUATIONS
Persisted states: `Draft`, `Submitted`, `Needs_Correction`, `Approved`, `Rejected`, `Superseded`.
- Allowed transitions: `Draft -> Submitted`; `Submitted -> Needs_Correction`, `Approved`, or `Rejected`; `Needs_Correction -> Submitted`; `Approved -> Superseded` only after a linked replacement evaluation is Approved. `Rejected` and `Superseded` are terminal; a rejected attempt requires a new evaluation record.
- Only authorized Administration/Committee Chair or exact delegated System Admin may evaluate/review/approve. Evaluator cannot approve their own evaluation by default. Project membership, task assignment, and project visibility do not grant evaluation access.
- Approved evaluations are immutable. A correction creates a linked new evaluation; prior approved evaluation remains current until replacement approval, then becomes Superseded. Only Approved current evaluations count in confirmed project evaluation reporting. Reasons/history required; no hard delete.

### 16.8 PROGRAM_EVALUATIONS
Persisted states: `Draft`, `Submitted`, `Needs_Correction`, `Approved`, `Rejected`, `Superseded`.
- Allowed transitions: `Draft -> Submitted`; `Submitted -> Needs_Correction`, `Approved`, or `Rejected`; `Needs_Correction -> Submitted`; `Approved -> Superseded` only after a linked replacement evaluation is Approved. `Rejected` and `Superseded` are terminal; a rejected attempt requires a new evaluation record.
- Only authorized Administration/Committee Chair or exact delegated System Admin may evaluate/review/approve. Evaluator cannot approve their own evaluation by default. Enrollment, trainer assignment, attendance, and survey participation do not grant evaluation access.
- Approved evaluations are immutable. Corrections create linked new evaluations; prior approved result remains current until replacement approval. Only Approved current evaluations count in confirmed program evaluation reporting. Reasons/history required; no hard delete.
- This is separately enforced for PROGRAM_EVALUATIONS even though it intentionally uses the same evaluation-review vocabulary as PROJECT_EVALUATIONS.

### 16.9 IMPACT_INDICATORS
Persisted states: `Draft`, `Active`, `Inactive`, `Archived`.
- Allowed transitions: `Draft -> Active` or `Archived`; `Active -> Inactive` or `Archived`; `Inactive -> Active` or `Archived`. `Archived` is terminal.
- Activation requires an eligible parent plan (Approved or Active), complete indicator definition, measurement unit, and target/measurement rules. Deactivation stops new measurements but retains all historical baselines, measurements, and follow-ups.
- Once measurements/baselines exist, changing unit or changing the meaning of definition/target requires a new indicator version or separately audited change workflow. No silent reinterpretation, cascade delete, or hard delete.

### 16.10 ANNUAL_PERFORMANCE_REVIEWS
Persisted states: `Draft`, `In_Progress`, `Submitted`, `Needs_Correction`, `Approved`, `Published`, `Archived`.
- Allowed transitions: `Draft -> In_Progress`; `In_Progress -> Submitted`; `Submitted -> Needs_Correction` or `Approved`; `Needs_Correction -> In_Progress`; `Approved -> Published`; `Published -> Archived`.
- Preparation requires explicit assignment. Approval and publication require separate exact authority; preparer cannot approve their own review by default. Return for correction requires reviewer reason/instructions.
- Only Published safe summary fields are visible through the Member projection. Publishing never exposes underlying private monthly evaluations, comments, scores, or restricted evidence. Approved/Published content is immutable; material correction requires a separately versioned replacement review, not silent edits. No hard delete.

### 16.11 PERFORMANCE_RECOMMENDATIONS
Persisted states: `Draft`, `Open`, `In_Progress`, `Blocked`, `Completed`, `Cancelled`, `Archived`.
- `Overdue` is derived/display-only when `due_date < current_timestamp` and persisted status is not `Completed`, `Cancelled`, or `Archived`. Never persist or accept client writes for Overdue.
- Allowed persisted transitions: `Draft -> Open` or `Cancelled`; `Open -> In_Progress`, `Blocked`, `Completed`, or `Cancelled`; `In_Progress -> Blocked`, `Completed`, or `Cancelled`; `Blocked -> Open`, `In_Progress`, or `Cancelled`; `Completed -> Archived`; `Cancelled -> Archived`. `Completed` and `Cancelled` are terminal except archival.
- Assigned Member may submit progress only on their own assigned recommendation through the narrow permitted workflow. They cannot change source, assignment, due date, or close/cancel the recommendation. Completion/cancellation/reassignment require exact administrative permission; cancellation requires a reason and completion requires outcome/evidence where applicable.
- Recommendation status and linked task status are independent; never mirror or infer one from the other. A linked task does not grant access to the recommendation or its source. No hard delete.

### 16.12 Cross-workflow invariants
- Every status change is validated by a trusted server workflow; actor, timestamp, scope, and history are server-controlled and append-only.
- No hard deletion for any EPM workflow or its history. Terminal records remain queryable only to authorized roles and may be archived where explicitly allowed.
- A state called `Approved` is not automatically `Published`; publication is a separate explicit action wherever specified.
- `Overdue` is derived only for IMPACT_FOLLOW_UPS and PERFORMANCE_RECOMMENDATIONS; it is not a generic persisted EPM status.
- Similar labels in separate tables are independently enforced. No table may inherit another table's transition graph by name similarity.
- This consolidated decision closes the EPM lifecycle vocabulary blocker. Other physical blockers (typed recommendation source FKs, exact cross-module FK targets, transactional minimum-one-impact-plan-link enforcement, immutable correction/version schema, actor FK finalization) remain separate and must be resolved before DDL.
- Documentation/physical-design decision only; no migration or live Supabase change was made.
