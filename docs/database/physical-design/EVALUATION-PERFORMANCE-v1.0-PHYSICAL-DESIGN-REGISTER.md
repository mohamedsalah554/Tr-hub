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
- Baseline and follow-up representations are approved in section 12: typed IMPACT_BASELINE_MEASUREMENTS rows and multiple independent IMPACT_FOLLOW_UPS rows; do not store either as JSON/JSONB.

## 5. Actor and ownership FK mapping

**Actor/Member identity mapping is approved** in section 21 (2026-12-08):
- Human actors and audit actors -> `trhub.user_accounts(id)`.
- Evaluated Member, owner, assignee, and recipient -> `trhub.members(id)`.
- Account-to-Member association remains the explicit `user_accounts.member_id` relationship; the two IDs are never interchangeable.
- Append-only history uses the approved constrained `actor_kind` model (`User`, `System`, `Service`) with the required account/nullability checks.

Cross-module business references:
- `project_id` -> `trhub.projects(id)`.
- `program_id` -> `trhub.training_programs(id)`.
- `evidence_document_id` -> `trhub.documents(id)`.
- `linked_task_id` -> `trhub.tasks(id)`.

All parent module tables must exist before the EPM migration that references them. Use `ON DELETE RESTRICT` for historical relationships; no cascading deletion of evaluation history. The exact logical target names and PK convention are recorded in section 19; final physical parent definitions and migration order must still be verified before DDL.

## 6. Lifecycle values — approved table-specific workflows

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
4. CLOSED AS DESIGN (2026-12-08): `PERFORMANCE_RECOMMENDATIONS` typed source targets and eligibility states approved in section 18.5. DDL still requires exact cross-module physical target names.
5. CLOSED: impact plan and follow-up owner is a Member mapped to `owner_member_id`; see section 10.
6. PARTIALLY CLOSED (2026-12-08): exact logical target table/key names are mapped in section 19 (`PROJECTS(id)`, `TASKS(id)`, `TRAINING_PROGRAMS(id)`, `DOCUMENTS(id)`). Physical DDL dependency/order and final parent-table definitions remain a gate before EPM migrations.
7. CLOSED AS DESIGN (2026-12-08): enforce the minimum-one typed project/program link invariant using PostgreSQL DEFERRABLE INITIALLY DEFERRED constraint triggers; implementation and local transaction tests remain required before migration.
8. CLOSED AS DESIGN (2026-12-08): immutable history/correction schema is specified in section 17. Remaining work is DDL preparation, exact physical target mapping, hash helper verification, and local tests.
9. CLOSED AS DESIGN (2026-12-08): actor FK mapping and User/System/Service history actor_kind are approved in section 21. Physical DDL and local verification remain required.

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
- This consolidated decision closes the EPM lifecycle vocabulary blocker. Remaining physical blockers at that point were typed recommendation source FKs, exact cross-module FK targets, transactional minimum-one-impact-plan-link enforcement, immutable correction/version design, and actor FK finalization. The immutable correction/version design is now CLOSED AS DESIGN in section 17; implementation prerequisites remain before DDL.
- Documentation/physical-design decision only; no migration or live Supabase change was made.
 

## 17. Immutable History & Versioning — approved physical design (2026-12-08)

### 17.1 Scope and principles
The user approved the three-layer architecture: (1) live business records, (2) immutable content snapshots, and (3) append-only workflow/event history. The four supporting tables below are physical support structures, not new business modules:
- `EPM_RECORD_HISTORY`
- `EPM_RECORD_VERSIONS`
- `EPM_CORRECTION_LINKS`
- `EPM_EVALUATION_VERSION_DETAILS`

The design applies to EPM records and their sensitive history. It does not replace PostgreSQL audit/security logging, application logs, or the existing business tables. Business workflow state remains on its owning business row; history and versions are append-only evidence.

### 17.2 Typed subject references — no polymorphic entity IDs
Both `EPM_RECORD_HISTORY` and `EPM_RECORD_VERSIONS` must identify their subject through typed nullable FK columns, never an unconstrained `entity_type + entity_id` pair. The typed subject set covers:
- `MEMBER_EVALUATION_PERIODS`
- `MEMBER_PERFORMANCE_EVALUATIONS`
- `MEMBER_EVALUATION_CRITERIA`
- `MEMBER_EVALUATION_SCORES`
- `MEMBER_EVALUATION_WEIGHTS`
- `COMMITTEE_PERFORMANCE_INDICATORS`
- `COMMITTEE_KPI_MEASUREMENTS`
- `COMMITTEE_PERFORMANCE_REVIEWS`
- `PROJECT_EVALUATIONS`
- `PROGRAM_EVALUATIONS`
- `IMPACT_MEASUREMENT_PLANS`
- `IMPACT_INDICATORS`
- `IMPACT_BASELINE_MEASUREMENTS`
- `IMPACT_MEASUREMENTS`
- `IMPACT_FOLLOW_UPS`
- `ANNUAL_PERFORMANCE_REVIEWS`
- `PERFORMANCE_RECOMMENDATIONS`

Each supporting row has exactly one populated typed subject FK; all other subject FK columns are NULL. Enforce with a database CHECK that sums the non-NULL subject references to exactly one, plus real FK constraints using `ON DELETE RESTRICT`. Exact physical target table names and column names must be mapped against the final EPM and cross-module physical schemas before DDL; the logical entity names above are not permission to invent table names.

### 17.3 EPM_RECORD_HISTORY — append-only event ledger
Required columns:
- `id UUID PRIMARY KEY`
- the 17 typed nullable subject FK columns listed in 17.2, exactly one populated
- `event_type TEXT NOT NULL` with a closed allowlist enforced by CHECK/reference catalog (e.g. `Created`, `Submitted`, `Correction_Requested`, `Verified`, `Approved`, `Rejected`, `Reopened`, `Superseded`, `Published`, `Archived`, `Field_Corrected`, `Status_Changed`)
- `from_status TEXT NULL`, `to_status TEXT NULL` (informational snapshots; actual state remains on the business row and is validated against that table's own lifecycle)
- `actor_kind TEXT NOT NULL` CHECK limited to `User`, `System`, `Service`.
- `actor_user_id UUID NULL` FK to `trhub.user_accounts(id)` with `ON DELETE RESTRICT`.
- Actor consistency CHECK: `User` requires non-NULL `actor_user_id`; `System` and `Service` require NULL `actor_user_id`. Both fields are server-controlled by trusted workflows; no client-supplied actor classification.
- `occurred_at TIMESTAMPTZ NOT NULL DEFAULT transaction_timestamp()` (server-generated; client cannot supply/override)
- `reason TEXT NULL`; mandatory for every workflow action whose lifecycle requires a reason
- `change_summary JSONB NULL` for allowlisted, non-secret metadata only; never store passwords, tokens, session secrets, or duplicate sensitive comments here
- `record_version_id UUID NULL` FK to `EPM_RECORD_VERSIONS(id)` with `ON DELETE RESTRICT`
- `request_id UUID NULL` for idempotency/correlation; unique partial index where non-NULL with event type and subject
- `created_at` is the event timestamp; no mutable `updated_at`

Indexes:
- one partial index per typed subject FK with `occurred_at DESC`
- `(actor_user_id, occurred_at DESC)` as a partial index where `actor_user_id IS NOT NULL`.
- `(actor_kind, occurred_at DESC)`.
- `(event_type, occurred_at DESC)`
- unique idempotency key for non-NULL request identifiers.

### 17.4 EPM_RECORD_VERSIONS — immutable full snapshots
Required columns:
- `id UUID PRIMARY KEY`
- the same 17 typed nullable subject FK columns, exactly one populated
- `version_chain_id UUID NOT NULL`: lineage token shared by the original record and any replacement records in the same correction chain; it is not a polymorphic record reference
- `version_number INTEGER NOT NULL CHECK (version_number > 0)`, unique with `version_chain_id`
- `snapshot_schema_version SMALLINT NOT NULL CHECK (snapshot_schema_version > 0)`
- `snapshot JSONB NOT NULL`: complete, allowlisted business snapshot for that record family, with a documented schema version; never include authentication secrets
- `content_hash BYTEA NOT NULL`: SHA-256 digest computed by the trusted database/version writer over canonical snapshot bytes and schema version
- `version_reason TEXT NOT NULL`
- `created_by_user_account_id UUID NOT NULL` FK to `trhub.user_accounts(id)` with `ON DELETE RESTRICT`
- `created_at TIMESTAMPTZ NOT NULL DEFAULT transaction_timestamp()`
- optional `source_request_id UUID` for idempotency.

Constraints and behavior:
- Unique `(version_chain_id, version_number)`; unique idempotency for non-NULL source request.
- Typed parent FK uses `ON DELETE RESTRICT`; never cascade-delete snapshots.
- The version writer verifies that the typed parent row's `version_chain_id` matches the version row and that the version number is the next number in the chain. A trusted validation trigger also verifies that `EPM_RECORD_HISTORY.record_version_id`, when populated, belongs to the exact same typed subject as the history row.
- Every versioned business row carries `version_chain_id UUID NOT NULL`; a new unrelated record receives a new UUID. A correction/replacement row inherits the original chain UUID. This is lineage metadata, not an access grant.
- Create snapshots at controlled material checkpoints: first submission, verification/approval/publication, authorized reopen, material definition changes, and correction/replacement. Do not snapshot every keystroke or harmless UI-only edit.
- The snapshot is a historical fact and cannot be updated or deleted. A schema change creates a new `snapshot_schema_version`; never reinterpret an old JSONB snapshot silently.
- Hash computation must be deterministic over canonical serialization; the exact canonicalization helper and pgcrypto availability are DDL prerequisites and must be tested locally. If pgcrypto is unavailable, do not silently substitute a weaker or client-supplied hash.

### 17.5 EPM_CORRECTION_LINKS — explicit replacement lineage
Required columns:
- `id UUID PRIMARY KEY`
- `prior_version_id UUID NOT NULL` FK to `EPM_RECORD_VERSIONS(id)` with `ON DELETE RESTRICT`
- `replacement_version_id UUID NOT NULL` FK to `EPM_RECORD_VERSIONS(id)` with `ON DELETE RESTRICT`
- `correction_kind TEXT NOT NULL` allowlisted by record family (e.g. measurement correction, evaluation replacement, authorized reopen version, indicator-definition revision)
- `reason TEXT NOT NULL`
- `created_by_user_account_id UUID NOT NULL` FK to `trhub.user_accounts(id)`
- `created_at TIMESTAMPTZ NOT NULL DEFAULT transaction_timestamp()`
- `applied_by_user_account_id UUID NULL` FK to `trhub.user_accounts(id)`
- `applied_at TIMESTAMPTZ NULL`
- optional `application_event_id UUID` FK to `EPM_RECORD_HISTORY(id)`.

Constraints and behavior:
- Prior and replacement version IDs must differ, belong to the same `version_chain_id` and same typed record family, and replacement version number must be greater. Enforce in a trusted trigger/function because a row CHECK cannot inspect referenced rows.
- One replacement version can have at most one prior-version link. Prevent cycles and branching current-lineage ambiguity through trusted workflow validation and uniqueness.
- `applied_at` and `applied_by_user_account_id` are either both NULL (pending/unapplied) or both non-NULL (applied); enforce with CHECK.
- A correction link is applied only in the same transaction that verifies/approves the replacement and updates the prior business record to its table-specific terminal/superseded state. If replacement is rejected, the prior approved/verified record remains current; the link remains historical and unapplied.
- This table records lineage, not permission. Reading either linked version still requires independent record/committee/field/document authorization.

### 17.6 EPM_EVALUATION_VERSION_DETAILS — normalized member-evaluation snapshot rows
Required columns:
- `id UUID PRIMARY KEY`
- `evaluation_version_id UUID NOT NULL` FK to `EPM_RECORD_VERSIONS(id)` with `ON DELETE RESTRICT`
- `criterion_id UUID NOT NULL` FK to the final physical member-evaluation criteria table with `ON DELETE RESTRICT`
- `criterion_code_snapshot TEXT NOT NULL`
- `criterion_name_snapshot TEXT NOT NULL`
- `weight_snapshot NUMERIC(5,2) NOT NULL CHECK (weight_snapshot BETWEEN 0 AND 100)`
- `score INTEGER NOT NULL CHECK (score BETWEEN 1 AND 10)`
- `weighted_score NUMERIC(5,2) NOT NULL`
- `created_at TIMESTAMPTZ NOT NULL DEFAULT transaction_timestamp()`

Constraints and behavior:
- Unique `(evaluation_version_id, criterion_id)`.
- A trusted validation function ensures the referenced version row is specifically a `MEMBER_PERFORMANCE_EVALUATIONS` version; it also verifies that the version's parent evaluation, period, criterion snapshot, and total applied weights are consistent.
- For a complete evaluation version, the sum of `weight_snapshot` equals exactly 100.00; enforce at the transaction boundary (deferred constraint trigger/trusted RPC), not a row CHECK.
- Rows are immutable after creation. Reopening creates a new evaluation version and new detail rows; the previous detail set remains intact.
- This table is restricted at least as tightly as the underlying member evaluation; Members never gain access to evaluator comments or restricted evidence through this table.

### 17.7 Transactional workflows
All snapshot creation, history append, correction-link application, and business-row state changes execute in one trusted PostgreSQL transaction (security-definer RPC or tightly controlled database trigger/service role):
1. Validate authenticated actor from trusted session context; never trust a client-supplied actor ID.
2. Validate exact permission, committee scope, record relationship, field allowlist, and table-specific transition.
3. Lock affected business rows and relevant version-chain rows with `SELECT ... FOR UPDATE`.
4. Validate optimistic/idempotency key and expected current state/version.
5. Create immutable snapshot/detail rows as required.
6. Append event history with server timestamp and reason.
7. Apply state/link updates only after all preconditions pass.
8. Commit atomically; any failure rolls back all effects.

Concurrent corrections must serialize; two replacements cannot both become current. Use row locks plus unique/partial constraints appropriate to each record family.

### 17.8 Immutability, privileges, RLS, and privacy
- Revoke direct client `INSERT/UPDATE/DELETE` on history, version, correction-link, and evaluation-version-detail tables. Writes only through trusted workflow functions/triggers.
- Deny UPDATE and DELETE through triggers/privileges even for ordinary administrative roles. Exceptional correction to an erroneous history event is represented by a new compensating event, never mutation.
- RLS is enabled on all four supporting tables. SELECT follows the exact source record's committee, role, field, workflow, and document/evidence scope. No broad table-level history access.
- Super Admin has authorized oversight; System Admin requires exact active delegation; Deputy Admin only with exact EPM permission and committee scope. Sensitive member evaluation data remains restricted; Members receive only their approved/released safe projections.
- No secrets, credentials, access tokens, session tokens, or unnecessary personal data in snapshots/history. Retention follows the source record's approved retention policy; no hard delete.
- Audit events and immutable business versions are separate concerns; security logs must not become a backdoor for business-data access.

### 17.9 DDL gates and explicit non-goals
Before writing migrations, confirm exact physical names for all 17 EPM target tables and the actor FK target; verify `user_accounts` exists with the approved key; choose the final canonical JSON serialization/hash implementation; define versionable fields and redaction schemas per record family; map current-row uniqueness rules per workflow; and test RLS on linked versions and history.
This design does not create migrations, run SQL, alter live Supabase, or decide retention durations. It is the approved physical design for subsequent local DDL/test preparation only. See PHYSICAL-DESIGN-READINESS-REVIEW-2026-12-08.md for the full cross-module readiness assessment.


## 18. PERFORMANCE_RECOMMENDATIONS typed source mapping — APPROVED (2026-12-08)

**Status:** Approved physical design; DDL and local verification remain gated. The approved logical entity currently has `source_type` and `source_id`; these must not be implemented as an unconstrained polymorphic reference.

### 18.1 Approved allowed source kinds
A recommendation is an actionable follow-through item derived from a finalized evaluation/review. The approved closed source set is:

| Logical source kind | Typed source FK column on PERFORMANCE_RECOMMENDATIONS | Source eligibility before recommendation creation |
|---|---|---|
| Member performance evaluation | `source_member_evaluation_id UUID NULL` -> `MEMBER_PERFORMANCE_EVALUATIONS(id)` | Source evaluation must be `Closed`; creation remains restricted to authorized recommendation creators and does not publish member evaluation details |
| Committee performance review | `source_committee_review_id UUID NULL` -> `COMMITTEE_PERFORMANCE_REVIEWS(id)` | Source review must be `Approved` |
| Project evaluation | `source_project_evaluation_id UUID NULL` -> `PROJECT_EVALUATIONS(id)` | Source evaluation must be `Approved` |
| Program evaluation | `source_program_evaluation_id UUID NULL` -> `PROGRAM_EVALUATIONS(id)` | Source evaluation must be `Approved` |
| Annual performance review | `source_annual_review_id UUID NULL` -> `ANNUAL_PERFORMANCE_REVIEWS(id)` | Source review must be `Approved` or `Published` |

The approved source set is deliberately limited to evaluation/review records that represent a formal assessment or committee decision. Raw KPI measurements, impact measurements, and follow-up occurrences are evidence/operational records rather than finalized assessment sources; they are not direct source kinds in this design. They may inform an eligible evaluation/review. Adding another source kind later requires an explicit change to this allowlist, FK, RLS, and acceptance tests.

### 18.2 Approved physical shape and integrity
Replace the logical `source_type + source_id` pair with the five typed nullable FK columns in 18.1. Do not persist a second writable `source_type`; the source kind is derived from the one populated FK for API/UI display.

Constraints:
- Exactly one of the five source FK columns must be non-NULL for every recommendation. Enforce with a CHECK expression over `IS NOT NULL` terms.
- Each source column is a real FK with `ON DELETE RESTRICT`; never cascade-delete a source or its recommendation.
- Add a partial index for each non-NULL source FK to support source-to-recommendations lookup.
- Do not add UNIQUE on a source FK: one evaluation/review may legitimately produce multiple independent recommendations.
- Once a recommendation is created, its source FK is immutable. If the wrong source was selected, cancel the incorrect recommendation with a reason and create a new one linked to the correct source; do not silently retarget its history.
- Keep `linked_task_id` as a separate typed FK to the Planning & Projects task table. A linked task is execution work, not the recommendation's origin/source.

Exact physical FK target table names and UUID key names must be confirmed against the final physical schemas of EPM before DDL. The logical target names in this approved design do not authorize guessed physical table names.

### 18.3 Trusted creation and source-state validation
Recommendation creation must go through a trusted workflow that:
1. Authenticates the actor from trusted session context.
2. Checks exact permission to create recommendations and committee scope.
3. Resolves exactly one populated source FK; rejects missing/multiple sources.
4. Verifies the referenced source exists and belongs to the same committee scope.
5. Verifies the source kind's own eligibility state from the table in 18.1; never apply a generic shared status rule.
6. Checks the actor's independent permission to use that source. A recommendation-create permission does not itself grant access to a restricted member evaluation or its private fields.
7. Writes the recommendation and immutable history event in one transaction.

For member evaluations, the workflow may validate the `Closed` state without copying private evaluator comments/scores into the recommendation. Safe source metadata only may be displayed. For all source kinds, source linkage never grants access to the source record, and source visibility never automatically grants permission to create/update/assign/complete the recommendation.

### 18.4 RLS, lifecycle, and lineage
- RLS independently validates recommendation committee scope, actor role/permission, source-row scope, and any linked-task scope. A task assignment or project/program membership does not grant recommendation access.
- Reading a recommendation must not reveal a hidden source record's private contents. Return only an authorized source label/reference or a non-disclosing unavailable marker where needed.
- The recommendation source FK is immutable. Changing the linked task does not change the source. Recommendation lifecycle remains the separately approved graph in section 16.11; linked task lifecycle remains independent.
- Source records are retained by `ON DELETE RESTRICT`. Archiving a source does not rewrite or erase the recommendation's origin; authorization still applies to each record independently.

### 18.5 Approval record — approved 2026-12-08
The user approved all five source kinds and eligibility states exactly as listed in 18.1. The five typed nullable FK columns, exactly-one-source CHECK, `ON DELETE RESTRICT`, per-source partial indexes, immutable source reference, and trusted source-state/scope validation are approved as the physical design. The logical `source_type/source_id` pair must not be implemented as an unconstrained polymorphic reference.

The approved source eligibility remains table-specific: member evaluation `Closed`; committee performance review `Approved`; project evaluation `Approved`; program evaluation `Approved`; annual performance review `Approved` or `Published`. Multiple recommendations may reference the same source. The linked task remains a separate relationship and never replaces the source.

Blocker #4 is CLOSED AS DESIGN. Exact physical table/key names, source-row RLS, and local workflow tests remain implementation prerequisites. This approval does not authorize DDL or changes to live Supabase.


## 19. Cross-module FK target map — logical names confirmed (2026-12-08)

The approved logical module inventories and database-wide key convention establish the following exact target names. Every operational table uses `id UUID` as its primary key. These mappings are design-level confirmations; they do not assert that the parent module's physical DDL or migration has already been created.

| EPM source field / relationship | Exact target | FK column type | Integrity rule |
|---|---|---|---|
| `PROJECT_EVALUATIONS.project_id` | `trhub.projects(id)` | UUID | `ON DELETE RESTRICT`; project and evaluation must share committee scope |
| `IMPACT_PLAN_PROJECT_LINKS.project_id` | `trhub.projects(id)` | UUID | `ON DELETE RESTRICT`; project and impact plan must share committee scope |
| `PROGRAM_EVALUATIONS.program_id` | `trhub.training_programs(id)` | UUID | `ON DELETE RESTRICT`; program and evaluation must share committee scope |
| `IMPACT_PLAN_PROGRAM_LINKS.program_id` | `trhub.training_programs(id)` | UUID | `ON DELETE RESTRICT`; program and impact plan must share committee scope |
| `IMPACT_MEASUREMENTS.evidence_document_id` | `trhub.documents(id)` | UUID NULL | `ON DELETE RESTRICT`; evidence document must be independently authorized and safe for this measurement |
| `PERFORMANCE_RECOMMENDATIONS.linked_task_id` | `trhub.tasks(id)` | UUID NULL | `ON DELETE RESTRICT`; task link is execution context only and grants no recommendation/source access |

### 19.1 Parent module table names and dependencies

- Planning & Projects: `PROJECTS` and `TASKS` are the exact logical entities; their primary key is `id UUID`.
- Training Management: `TRAINING_PROGRAMS` is the exact logical entity; its primary key is `id UUID`.
- Documents Management: `DOCUMENTS` is the central document entity; its primary key is `id UUID`. Supporting logical entities include `DOCUMENT_CATEGORIES`, `DOCUMENT_VERSIONS`, `DOCUMENT_LINKS`, `DOCUMENT_ACCESS_RULES`, `DOCUMENT_TAGS`, `DOCUMENT_TAG_LINKS`, and `DOCUMENT_ACCESS_LOG`.
- The approved Documents design uses one central `DOCUMENTS` record with typed optional links; a document link is not interchangeable with the document's identity FK used by EPM evidence.
- All listed cross-module references remain same-schema typed FKs; no polymorphic `entity_type/entity_id` fallback is permitted for these EPM relationships.

### 19.2 DDL sequencing and authorization gates

1. Create and verify IAM parent tables (`members`, `user_accounts`) first.
2. Create Planning & Projects parent tables (`projects`, `tasks`) and Training Management (`training_programs`) before EPM.
3. Create Documents Management (`documents`) before EPM evidence references.
4. EPM migration then adds the typed FKs above with `ON DELETE RESTRICT`; all referenced columns must be UUID primary keys and have supporting indexes on the EPM-side FK columns.
5. Trusted workflows and RLS must validate same-committee scope and independent source/document/task authorization. FK existence alone is not authorization.
6. Verify actual parent DDL, constraint names, indexes, and migration ordering in a local/branch database before generating or applying the EPM migration. Live Supabase remains untouched.

### 19.3 Explicitly unresolved
- Final physical definitions and migration identifiers for the parent modules are not yet present in this repository; this section records logical target names only.
- Actor FK mapping is approved in section 21; physical DDL and local verification remain implementation work.
- The transactional minimum-one-project-or-program link invariant is approved in section 20 and CLOSED AS DESIGN; deferred trigger implementation and concurrency tests remain prerequisites.


## 20. Impact Plan minimum-one typed link invariant — approved (2026-12-08)

The user approved PostgreSQL deferred constraint triggers as the authoritative enforcement mechanism for the cross-table invariant:

> Every persisted `IMPACT_MEASUREMENT_PLANS` row must have at least one valid row across `IMPACT_PLAN_PROJECT_LINKS` and `IMPACT_PLAN_PROGRAM_LINKS` at transaction commit.

### 20.1 Required enforcement behavior
- Implement a shared trusted validation routine and constraint triggers declared `DEFERRABLE INITIALLY DEFERRED`.
- Cover plan insertion/update and INSERT/UPDATE/DELETE on both typed link tables. A transaction may create a plan and add its first project/program link in any order; validation occurs at transaction end.
- At commit, reject a plan with zero project links AND zero program links. A project-only plan, program-only plan, or plan with both link types is valid.
- On link reassignment, validate both the old and new `plan_id` values at transaction end. Deleting one link is allowed if another valid link remains; deleting the final link is rejected.
- If the parent plan no longer exists because an authorized operation removed it, the validator may skip the missing parent; however, hard deletion of historical EPM plans remains prohibited by the approved retention policy.
- The check must count actual typed relationship rows and validate each referenced project/program belongs to the same committee scope as the plan. A valid FK alone is insufficient.
- Concurrent transactions must not be able to each remove/alter different final links and jointly commit an invalid plan. The implementation must serialize validation per plan (for example, lock the parent plan row with an appropriate row lock inside the trusted validator) and include concurrency tests.
- Constraint enforcement must not depend on client-side checks, API sequencing, or a CHECK constraint attempting to query another table.

### 20.2 Security and implementation requirements
- Trigger functions are server-owned, use a pinned safe `search_path`, and expose no client-callable bypass. Any SECURITY DEFINER implementation must have a narrowly controlled owner and explicit privilege review.
- RLS remains independently enforced for plan and link rows. Trigger execution must validate committee scope through trusted database logic without turning link existence into user access.
- Do not grant client roles direct execution of internal validation helpers. Trusted write workflows may create a plan and its links atomically.
- Local/isolated-branch tests must cover create-with-link in one transaction, project-only, program-only, both, no-link commit rejection, removal of one of multiple links, final-link deletion rejection, link reassignment, cross-committee link rejection, rollback behavior, and concurrent final-link removal.
- The approved design does not authorize generating/applying a migration or changing live Supabase.

### 20.3 Decision status
Blocker #7 is CLOSED AS DESIGN. The trigger implementation, migration, security review, and local integrity/concurrency tests remain execution prerequisites.


## 21. Actor identity FK mapping — APPROVED (2026-12-08)

Read-only inspection of the existing `trhub` IAM schema confirms:
- `trhub.user_accounts.id` is the technical account identity PK.
- `trhub.user_accounts.member_id` references `trhub.members(id)`.
- Existing IAM audit/assignment actor references (including `members.created_by/updated_by/archived_by`, `user_accounts.created_by/updated_by/archived_by`, `member_positions.assigned_by`, and `audit_log.actor_user_id`) target `trhub.user_accounts(id)`.
- Business-member references such as `user_accounts.member_id` and `member_positions.member_id` target `trhub.members(id)`.

### 21.1 Approved EPM mapping

| EPM field purpose | Proposed physical column convention | FK target |
|---|---|---|
| Evaluator / reviewer / preparer / approver / recorder / submitter / verifier / publisher / completer / canceller / reassignment actor | `*_by_user_id` or the already approved semantic actor column | `trhub.user_accounts(id)` |
| Record audit actor: created / updated / archived | `created_by`, `updated_by`, `archived_by` | `trhub.user_accounts(id)` |
| Member being evaluated | `member_id` | `trhub.members(id)` |
| Member owner / assignee / recommendation recipient / follow-up owner | `owner_member_id`, `assigned_member_id` | `trhub.members(id)` |
| Account's associated member, where needed | `member_id` on `user_accounts` | `trhub.members(id)` |

A person performing an action is always identified by their technical account (`user_accounts.id`), even when that account belongs to a committee Member. A person who is the subject, owner, or assignee of a business record is identified by the Member record (`members.id`). Do not overload one UUID column to mean both.

### 21.2 System-generated events
For append-only EPM history, a human action must carry `actor_user_id UUID NOT NULL` -> `user_accounts(id)`. If approved workflows need autonomous system/service events, represent that explicitly with a constrained `actor_kind` (for example `User`, `System`, `Service`) and a nullable `actor_user_id`; enforce that `User` requires an account FK and `System/Service` requires a null account FK. Do not invent fake user accounts or use a polymorphic actor ID. This actor_kind design is approved.
 
### 21.3 Referential integrity and nullability
- All actor/account FKs use UUID -> `trhub.user_accounts(id)`; all Member subject/owner/assignee FKs use UUID -> `trhub.members(id)`.
- Use `ON DELETE RESTRICT` for historical actor and Member references. Accounts and Members are disabled/archived, not hard-deleted.
- Actor fields required by a workflow are NOT NULL; nullable audit actor fields are allowed only where bootstrap/system-originated writes are explicitly supported and documented. Do not make every actor column nullable by default.
- Audit actor values and timestamps are server-derived, not client-supplied. Client payloads cannot set or rewrite actor IDs.
- An account being linked to a Member does not make `user_accounts.id` and `members.id` interchangeable; RLS evaluates account permissions and Member record scope separately.
- No FK from an actor column to both tables, no unconstrained `actor_type + actor_id` polymorphic pair, and no implicit fallback from account ID to member ID.

### 21.4 Approval and implementation gate
Approved by the user on 2026-12-08, including the explicit `actor_kind` distinction for autonomous System/Service history events. **Blocker #9 (actor FK mapping) is CLOSED AS DESIGN.** Physical DDL must implement the mapping and constraints exactly as approved. This approval does not authorize applying migrations to live Supabase; physical implementation, local tests, and the separate live-change approval gate remain in force.
