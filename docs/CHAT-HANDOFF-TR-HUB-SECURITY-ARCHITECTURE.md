# TR Hub — Chat Handoff: Security Architecture & RLS Review

Updated: 2026-12-08
Repository: https://github.com/mohamedsalah554/Tr-hub
Branch: main
Supabase project ref: rdukbgwaxfrjqnhvnhvi (eu-central-1)

## How to continue
Continue the existing TR Hub security architecture and RLS design review from the exact stopping point below. Do not restart the project, repeat approved decisions, or ask the user to restate them. Speak Egyptian Arabic. The user expects practical progress, repo updates, and verification.

**Immediate next step:** Continue the table-by-table Planning & Projects RLS matrix from `docs/security/RLS-RECORD-SCOPE-MATRIX-v1.0.md`. The three policy decisions below are approved. Next, map every entity to SELECT/INSERT/UPDATE/DELETE scope, field restrictions, workflow, audit/history, and related-table inheritance. Then review modules 3–9 in order and consolidate the complete matrix.

## Approved project scope
- Single committee system for Qalyubia Training & Development Committee; no subcommittees.
- Every committee member will have an account.
- Only surveys are public; all other system areas require authentication.
- Arabic RTL UI.
- Annual, quarterly, and monthly plans; one yearly plan.
- Nine approved modules:
  1. Identity & Access Management
  2. Planning & Projects
  3. Training Management
  4. Evaluation & Performance Management
  5. Meetings & Approvals
  6. Documents Management
  7. Communication & Notifications
  8. Surveys Management
  9. Reports & Analytics
- PRD v0.2, sitemap, user flows, conceptual ERD, Repo Blueprint v1.0, Master Database Design v1.0 and logical groups 1–9 approved.
- Repository is public: `mohamedsalah554/Tr-hub`.

## Approved technical roles and authority
- `super_admin`: exactly one account; global IAM/security, audit, export, global settings. Only Super Admin can view audit. No ordinary admin can create/assign/modify another Super Admin. Recovery must restore the same sole identity through a separately designed, strongly verified, audited break-glass process.
- `system_admin`: technical/day-to-day administration only through explicit granular delegation from Super Admin. No blanket admin powers; no Super Admin lifecycle, audit, export, session revocation, or security-sensitive global settings.
- `deputy_admin`: broad operational authority across modules 2–9 within committee scope, including normal create/view/update/publish/approve/archive actions, but not IAM/account lifecycle, credentials, role/permission control, session revocation, global/security settings, audit, or export. Sensitive information remains separately gated.
- `member`: own profile and approved contact fields, assigned/owned/participating records, own attendance/certificates/evaluations, invited surveys, explicitly shared docs. No committee-wide access by default beyond the explicit Planning published-plan exception below.
- Self-service profile edits limited to approved contact fields; no self-edit of identity, official membership data, positions, status, roles, permissions, or other members.

## Approved account lifecycle
- `active`: normal protected access according to effective permissions and scope.
- `pending`: dedicated first-login password-change-only flow; no normal modules/APIs/profile/data reads.
- `locked`, `disabled`, `archived`: no ordinary protected access; disabled/archived sessions must fail protected-request checks.
- State is server-managed and transitions audited.

## Approved permission/session architecture
- V1 permissions use role-based permissions plus narrowly scoped administrative delegation.
- Direct user-to-permission grants are not supported in v1; `user_permissions` must not contribute to effective permissions.
- Super Admin singleton: exactly one.
- Revocation propagation ceiling: 60 seconds; every protected request checks authoritative identity, lifecycle, and effective authorization. Revocation events invalidate cache sooner where possible.
- Protected operations pass through a trusted server-side gateway; client Data API remains disabled unless equivalent enforcement is proven.
- JWT must be bound to the active row in `trhub.user_sessions`; do not assume provider session references are populated.
- Authorization helpers belong in non-exposed `private` schema; prefer SECURITY INVOKER. Any SECURITY DEFINER must follow the documented hardened pattern.
- Deny by default; DELETE denied by default; archive/soft-delete preferred.

## Planning & Projects decisions approved in this chat
1. **Published plans and objectives:** Every committee Member can read published annual/quarterly/monthly plans and published objectives committee-wide. Draft/unpublished plans are hidden. Read-only only. Internal KPI measurements/history excluded. This does not grant access to linked projects/tasks.
2. **Project team visibility:** An active project team Member can read the full non-sensitive project workspace (details, linked objectives, milestones, progress updates, deliverables subject to the linked document's confidentiality rules). Membership is time-bounded and grants no blanket edit/admin rights. It does not expose other members' assignments/private updates, sensitive evaluations, restricted docs, or unrelated records.
3. **Task assignee permissions:** An assigned Member can read task details and permitted project context; update only their own assignment status through allowed transitions; add execution/progress updates; submit deliverables; record delay reasons/extension requests. No reassigning, editing another member's assignment, changing authoritative due date, deleting, or final close/approval without separate authority/workflow. Actor attribution and history required.

## Current security documentation and tests
- `docs/security/AUTHORIZATION-ARCHITECTURE-v1.0.md`: architecture and approved IAM/Planning decisions.
- `docs/security/PERMISSION-CATALOG-v1.0.md`: granular permission vocabulary; not seeded live.
- `docs/security/PERMISSION-MATRIX-v0.2.md`: role baseline and catalog reference.
- `docs/security/RLS-RECORD-SCOPE-MATRIX-v1.0.md`: Planning scope baseline; continue expanding table-by-table.
- `supabase/tests/iam-authorization-acceptance-cases.md`: IAM-001–IAM-121 and Planning tests PP-001–PP-018.
- `docs/IMPLEMENTATION-STATUS.md`: implementation status and decisions.

## Live Supabase state and hard safety boundaries
- Schema `trhub` contains 13 IAM tables: members, user_accounts, system_roles, permissions, user_roles, role_permissions, user_permissions, organizational_positions, member_positions, password_reset_log, audit_log, user_sessions, login_attempts.
- All 13 have RLS enabled, currently no RLS policies, and no Data API grants/USAGE for anon/authenticated/service_role. No helper functions; no module tables 2–8 yet.
- `relforcerowsecurity=false`.
- Seed currently has 4 roles, 6 permissions, 12 role_permissions, 5 organizational positions; no members/user_accounts. Existing live seed includes legacy coarse permission keys and `audit.view` grants to System Admin and Deputy Admin, which conflicts with the approved target. Do not treat the live seed as compliant or change it until the complete policy model and tests are ready.
- A manually created Supabase Auth test user exists but is not linked to IAM and has not signed in. User explicitly does not want login testing now. Do not create/modify/delete users or test user.
- 0011 migration applied successfully: allows multiple distinct concurrent positions per member but prevents overlapping same-position assignments. Smoke tests passed with fixtures rolled back.
- No Edge Functions. SMTP not configured; no email recovery v1. Leaked password protection advisor warning remains.
- `user_permissions` and `user_roles` currently lack expiry columns. JWT-to-session binding remains to be confirmed.
- **Do not modify live Supabase** (policies, grants, helpers, schema, Auth settings, tokens, users, sessions, or permission seed) during this design review. Documentation/tests only unless separately authorized after secure design and test review.

## Current implementation reality
- Vite/React foundation and Arabic RTL dashboard exist.
- IAM screen is a local-only mock preview, not live Supabase account management.
- No real CRUD/account management is connected yet.
- CI checks TypeScript, tests, and production build. Verify latest run before saying it passed.

## Immediate continuation sequence
1. Continue Planning & Projects table-by-table matrix. Use the approved detailed Master Database Design v1.0; if source detail is missing, reopen exact source file rather than infer.
2. For every table, map role action scope, record relationships, field scope, workflow, membership/assignment time bounds, audit/history, and cross-table leakage cases.
3. Add acceptance tests as the matrix grows; IDs PP-019 onward.
4. Review modules 3–9 one at a time, using Master Database Design v1.0 source terminology and actual entities.
5. Produce consolidated RLS matrix v1.0 and verify all decisions against test cases.
6. Update implementation status and this handoff before moving into physical policy implementation.
7. Only after review and approval, plan implementation/migrations/helpers/policies and security tests. Keep live Supabase untouched until explicitly authorized.

## Working rules
- Keep all user-facing responses in Egyptian Arabic.
- Do not repeat settled decisions or ask the user to repeat project context.
- Be explicit about what is approved, proposed, pending, and actually implemented.
- Never claim GitHub/Supabase changes succeeded without successful tool results and verification.
- Do not expose service-role credentials or place them in the browser.
- No live auth/login testing now.


## Latest continuation checkpoint — 2026-12-08
- Planning & Projects table-by-table matrix has been expanded for 19 entities in `docs/security/RLS-RECORD-SCOPE-MATRIX-v1.0.md`.
- Planning acceptance cases now continue from PP-019 through PP-045.
- Typed task context entities are `TASK_PROJECT_LINKS`, `TASK_MEETING_LINKS`, and `TASK_PROGRAM_LINKS`; do not revive polymorphic `TASK_CONTEXT_LINK`.
- Next sequence remains modules 3–9 in order: Training Management, Evaluation & Performance Management, Meetings & Approvals, Documents Management, Communication & Notifications, Surveys Management, Reports & Analytics.
- Preserve all approved roles, boundaries, and Planning exceptions. Continue docs/tests only; live Supabase remains untouched until the full design and test suite are complete and the user explicitly approves execution.


## Latest continuation checkpoint — Training Management RLS (2026-12-08)
- Training Management RLS matrix now covers all 18 approved logical entities in `docs/security/RLS-RECORD-SCOPE-MATRIX-v1.0.md`, section 8 and its subsections 8.1–8.19.
- Training acceptance tests continue as TM-001–TM-045 in `supabase/tests/iam-authorization-acceptance-cases.md`.
- Preserve the approved workflows: three program types; six enrollment states and no waitlist; manual individual/bulk registration; no trainee self-registration or trainee login; Present/Absent/Late/Excused attendance; Present+Late counted and Excused excluded; attendance correction by Super Admin only with mandatory reason and before/after log; separate identity-linked session and final evaluations; optional session survey and separate final program survey; certificates remain outside this Training table set.
- Physical Design must carry the exact approved program-type and enrollment-state labels from the workflow decision record and resolve the evaluator FK target; do not invent values or schema.
- Next unit: Evaluation & Performance Management. Continue docs/tests only; no live Supabase change until all module designs/tests are complete and user explicitly approves execution.


## Latest continuation checkpoint — Evaluation & Performance Management RLS (2026-12-08)
- RLS matrix covers all 16 approved Evaluation & Performance Management entities in sections 12–15.
- Acceptance test specifications EPM-001–EPM-058 are in supabase/tests/iam-authorization-acceptance-cases.md.
- Preserve monthly mandatory Member evaluation: one per Member/period; score 1–10; only authorized Administration and Committee Chair evaluate/approve; Member cannot self-evaluate or add comments and sees own released/approved result only; reopen requires permission, reason, and prior/new versions; no hard delete.
- Preserve historical criterion/weight snapshots and 100% completed weight total; KPI/review history; Administration/Chair-only project/program evaluations; impact plans/indicators/measurements/follow-ups; analytical annual review; recommendations with independently authorized task links.
- Physical Design must resolve actor FK targets, typed project/program parent FK names, typed recommendation source references, transactional impact-plan minimum-one-link enforcement, and immutable correction/version structures. EPM status/transition vocabulary and numeric precision/rounding are approved; see the consolidated lifecycle decision.
- Documentation/tests only; live Supabase remains untouched.
- Next approved module: Meetings & Approvals.


## Latest database continuation checkpoint — EPM physical design (2026-12-08)
- Read-only Supabase inspection confirms PostgreSQL 17.12, schema `trhub`, and 13 existing IAM tables; no EPM core tables exist yet.
- Correct architecture for impact plans: project-only, program-only, or both via typed IMPACT_PLAN_PROJECT_LINKS and IMPACT_PLAN_PROGRAM_LINKS. The earlier “exactly one parent” wording in EPM RLS docs was incorrect and has been corrected.
- EPM RLS matrix now includes both typed relationship tables; acceptance tests EPM-059–EPM-063 cover link scope, parent integrity, and non-inheritance. EPM-040 updated accordingly.
- MEMBER_PERFORMANCE_EVALUATIONS lifecycle labels confirmed from prior approved discussion: Open, In_Progress, Closed, Reopened. Do not apply these labels to other workflows.
- Superseded: EPM lifecycle labels/transitions, KPI/review period FK representation, numeric precision, unit vocabulary, and owner semantics are approved. Remaining DDL gates: typed source targets for PERFORMANCE_RECOMMENDATIONS, exact cross-module FK names, transactional impact-plan minimum-one-link enforcement, immutable correction/version structures, and final actor FK mapping.
- No migration or live schema/security change has been applied. Next: finish physical data dictionary and executable local/branch tests, then obtain explicit approval before any shared/live migration.


## EPM physical-design continuation — 2026-12-08
- Approved: `COMMITTEE_KPI_MEASUREMENTS.period_id` and `COMMITTEE_PERFORMANCE_REVIEWS.period_id` both reference `MEMBER_EVALUATION_PERIODS(id)` as the canonical monthly period.
- Updated physical-design register and RLS matrix; documentation only, no live schema changes.
- Continue resolving remaining blockers one at a time. Next decision: numeric KPI/impact value representation, units, precision/scale, and score rounding. Do not generate or apply live migrations until all design/test gates are complete and explicit execution approval is given.


## EPM numeric precision decision — 2026-12-08
- Approved KPI/impact numeric values and targets as `NUMERIC(18,6)`; preserve source precision and round only for display/reporting. Indicator unit defines interpretation.
- Approved weighted/final member scores as `NUMERIC(5,2)`; round once at final calculation/storage boundary and preserve criterion scores plus applied-weight snapshots.
- Updated physical-design register and RLS matrix; documentation only, no live Supabase changes.
- Superseded by approved EPM lifecycle, unit, baseline/follow-up, and owner decisions. Continue with structural blockers: typed recommendation sources, exact cross-module FK targets, transactional impact-plan link invariant, and immutable history/correction model.


## EPM physical-design decision — impact ownership approved (2026-12-08)
- Approved: impact measurement plan and impact follow-up owners are committee Members.
- Physical mapping: preserve logical field `owner`; implement as `owner_member_id UUID NOT NULL` referencing `trhub.members(id)` with `ON DELETE RESTRICT` in both EPM tables. Ownership does not independently grant access or permissions.
- Physical-design register, RLS matrix, and implementation status updated; documentation only. No migration or live Supabase change.
- Continue resolving remaining EPM blockers one at a time. Do not execute migrations until design/tests are complete and explicit approval is given.


## EPM measurement-unit decision — 2026-12-08
- Approved initial unit vocabulary: COUNT, PERCENTAGE, HOURS, DAYS, EGP, SCORE, OTHER (OTHER requires a custom unit label).
- Future units may be added via system settings in a supporting `MEASUREMENT_UNITS` catalog. Super Admin alone manages entries; System Admin and Deputy Admin can read. Referenced units are deactivated rather than deleted.
- KPI/impact indicator units reference the catalog. Never silently convert or reinterpret existing measurements when a unit changes; use an audited change/version workflow or block the change after measurements exist. Numeric storage remains NUMERIC(18,6).
- Updated physical-design register, RLS matrix, implementation status, and handoff. Documentation only; no live database changes.


## EPM baseline and follow-up decision — 2026-12-08
- Approved typed baseline measurements per impact indicator using supporting table `IMPACT_BASELINE_MEASUREMENTS` (plan_id, same-plan indicator_id, baseline_value NUMERIC(18,6), measured_at, source, optional non-negative sample_size, optional evidence document). One baseline per plan/indicator; no silent overwrite.
- Approved multiple independent `IMPACT_FOLLOW_UPS` rows as the physical representation of logical `followup_schedule`; no JSON schedule. Each occurrence is independently authorized and includes its own planned time, Member owner, findings, status, and completion time.
- Ownership alone does not grant access. Baseline and follow-up records remain restricted under EPM RLS rules.
- EPM lifecycle vocabulary is now closed. Remaining blockers: typed recommendation source targets; exact cross-module FK targets; transactional impact-plan minimum-one-link invariant; immutable correction/version model; final actor FK mapping. No live DB changes.


## EPM physical-design continuation — Impact Measurement Plan lifecycle approved (2026-12-08)
- `IMPACT_MEASUREMENT_PLANS` exact statuses approved: Draft, Under_Review, Approved, Active, On_Hold, Completed, Cancelled, Archived.
- Allowed transitions: Draft -> Under_Review; Under_Review -> Draft/Approved; Approved -> Active/Cancelled; Active -> On_Hold/Completed/Cancelled; On_Hold -> Active/Cancelled; Completed -> Archived; Cancelled -> Archived.
- Completed/Cancelled cannot be directly reopened. Trusted workflow only; actor/time/status history required; reasons required for return, hold, cancellation, and exceptional administration. No hard deletion.
- This lifecycle is specific to IMPACT_MEASUREMENT_PLANS and must not be generalized to other EPM tables.
- Updated documentation and acceptance cases only. Live Supabase remains untouched.
- Next EPM physical-design blocker: define exact lifecycle statuses/transitions for IMPACT_FOLLOW_UPS separately. Continue one workflow at a time; do not invent or reuse plan statuses.


## EPM continuation — Impact Follow-up lifecycle approved (2026-12-08)
- Approved presentation states for `IMPACT_FOLLOW_UPS`: Scheduled, In_Progress, Completed, Overdue, Cancelled.
- Overdue is derived/display-only if planned_at is before current_timestamp and persisted state is not Completed/Cancelled. Persist only Scheduled, In_Progress, Completed, Cancelled. Do not allow client writes to Overdue.
- Persisted transitions: Scheduled -> In_Progress/Cancelled; In_Progress -> Completed/Cancelled. Completed/Cancelled terminal. Cancellation requires reason; completion requires findings/completion data; actor/time server-derived; no hard delete. Exceptional corrections need a separately designed audited workflow.
- Owner designation alone grants no access; own-owner progress submission is limited to an explicitly permitted workflow. Keep access checks independent from plan/project/program visibility.
- Next: define lifecycle separately for the next EPM workflow; do not reuse plan or follow-up labels. Live Supabase remains untouched.


## EPM continuation — Impact Measurement lifecycle approved (2026-12-08)
- `IMPACT_MEASUREMENTS` approved labels: Draft, Submitted, Needs_Correction, Verified, Rejected, Superseded.
- Allowed transitions: Draft -> Submitted; Submitted -> Needs_Correction/Verified/Rejected; Needs_Correction -> Submitted; Verified -> Superseded only after its linked replacement is verified. Rejected and Superseded are terminal; a rejected attempt requires a new record.
- Recorder/submitter cannot verify the same measurement. Only Verified measurements feed confirmed impact reporting.
- A correction to a Verified measurement creates a new linked record; old remains current until replacement is verified, then old becomes Superseded. Retain full actor/time/reason history; no silent overwrite or hard delete.
- All EPM lifecycle vocabularies have been reviewed and approved together. Continue with the remaining structural physical-design blockers; live Supabase remains untouched.


## EPM handoff — consolidated lifecycle review approved (2026-12-08)
The user approved a single consolidated review of all remaining EPM workflows. Exact state labels, transitions, role/record scope, publication boundaries, derived overdue behavior, and correction/version controls are documented in section 16 of the physical-design register and section 18 of the RLS matrix.
- Periods: Scheduled/Open/Closed/Cancelled/Archived; no period reopen.
- Member evaluations retain Open/In_Progress/Closed/Reopened with controlled reasoned version-preserving reopen.
- Criteria retains is_active (no new status); score/weight rows inherit parent evaluation state.
- Committee indicators and impact indicators use Draft/Active/Inactive/Archived with versioned definitions.
- KPI measurements use Draft/Submitted/Needs_Correction/Verified/Rejected/Superseded, independently enforced; only Verified current values count.
- Committee reviews use Draft/Submitted/Needs_Correction/Approved/Rejected/Archived; publication is separate.
- Project and program evaluations each use Draft/Submitted/Needs_Correction/Approved/Rejected/Superseded; corrections after approval use linked replacements.
- Annual reviews use Draft/In_Progress/Submitted/Needs_Correction/Approved/Published/Archived; member visibility only through published safe projection.
- Recommendations use Draft/Open/In_Progress/Blocked/Completed/Cancelled/Archived; Overdue is derived, not persisted; task lifecycle remains independent.
- All EPM state/actor/time/history writes are trusted-server controlled; no hard delete. Existing impact plan/follow-up/measurement lifecycles remain unchanged.
- Lifecycle vocabulary blocker is closed. Continue with structural blockers: typed recommendation source FK design, exact cross-module FK targets, transactional minimum-one-link invariant, immutable correction/version schema, and actor FK finalization.
- Documentation only; live Supabase remains untouched.


## EPM handoff — Immutable History & Versioning approved (2026-12-08)
The user approved the three-layer immutable history architecture and proceeded to detailed fields/relationships/constraints.
- Four support tables: EPM_RECORD_HISTORY, EPM_RECORD_VERSIONS, EPM_CORRECTION_LINKS, EPM_EVALUATION_VERSION_DETAILS.
- History/version rows point to exactly one EPM subject through real typed FKs; no polymorphic entity_type/entity_id.
- Versions are schema-versioned JSONB snapshots with trusted deterministic SHA-256 hashes; business rows carry a version_chain_id for lineage. Replacement rows share lineage but are distinct records when workflow semantics require a replacement.
- Correction links connect prior/replacement version IDs; trusted validation checks same chain/family, increasing version, no branching/cycles, and applies replacement/supersession atomically after approval/verification.
- Append-only history captures event type, actor, server timestamp, reason, safe metadata, and optional version link. No direct client writes or history mutation.
- Member evaluation versions also have normalized criterion/weight/score detail rows, preserving criterion labels and applied weights.
- RLS for history/version/link/detail follows exact source record scope; lineage never grants access.
- Acceptance cases EPM-173–EPM-207 added.
- Continue DDL preparation only after exact physical table mapping, actor FK, snapshot canonicalization/hash prerequisite, redaction schemas, current-version uniqueness, and local RLS/concurrency test design. Live Supabase remains untouched.


## EPM handoff — PERFORMANCE_RECOMMENDATIONS typed sources approved (2026-12-08)
- Approved five typed sources and eligibility: member evaluation Closed; committee review Approved; project evaluation Approved; program evaluation Approved; annual review Approved or Published.
- Use five nullable typed FK columns and an exactly-one-source CHECK. Do not implement logical source_type/source_id as an unconstrained polymorphic FK.
- Source FKs use ON DELETE RESTRICT; source link is immutable; multiple recommendations may share one source; linked_task_id remains independent.
- Trusted creation validates actor permission, committee scope, source existence, and source-specific eligible state. Source-use permission is separate from recommendation-create permission. No private member-evaluation details may leak through recommendation metadata.
- RLS evaluates recommendation, source, and linked task independently. Archiving a source does not retarget or erase recommendation lineage.
- Acceptance cases EPM-208–EPM-225 added. Typed source mapping blocker closed as design; exact physical cross-module target names and local tests remain before DDL. Live Supabase unchanged.


## EPM cross-module target mapping checkpoint — 2026-12-08
- Exact logical targets identified: `PROJECTS(id)`, `TASKS(id)`, `TRAINING_PROGRAMS(id)`, `DOCUMENTS(id)`; all UUID PKs under `trhub`.
- EPM FK usage: Project Evaluations and Impact Plan project links -> PROJECTS; Program Evaluations and Impact Plan program links -> TRAINING_PROGRAMS; Impact Measurement evidence -> DOCUMENTS; Recommendation linked task -> TASKS.
- FK existence is not authorization. RLS independently checks committee scope and source/document/task permission. Project team, training participation, document links, or task assignment do not confer EPM access.
- Added acceptance cases EPM-226–EPM-236. Logical target-name gap is closed; physical parent DDL/migration order and local tests remain prerequisites.
- Remaining EPM gates: actor FK mapping, transactional minimum-one Impact Plan link, physical parent-table verification, snapshot hash helper/redaction, current-version uniqueness, and local RLS/concurrency tests. Live Supabase remains untouched.


## EPM decision checkpoint — Impact Plan minimum-one link enforcement approved (2026-12-08)
- Approved deferred PostgreSQL constraint triggers (`DEFERRABLE INITIALLY DEFERRED`) across impact plans and both typed link tables.
- At transaction commit every plan must have at least one project and/or program link. Project-only, program-only, and both are valid; zero-link plans and final-link removal are rejected.
- Validate old/new plan IDs on link reassignment, enforce same-committee scope, and serialize validation per plan to prevent concurrent transactions jointly removing the final link.
- Internal trigger helper is server-owned, safe-search_path pinned, and not client-callable. RLS/workflow authorization remains independent.
- Acceptance cases EPM-237–EPM-250 added. Design blocker #7 is closed; trigger DDL, migration, security review, and local tests remain. Live Supabase unchanged.


## EPM actor FK mapping — APPROVED (2026-12-08)
- Existing IAM schema confirms `user_accounts.id` for technical actors and `members.id` for business Member identities; `user_accounts.member_id` is the relationship between them, not an ID equivalence.
- Approved human actor fields -> `trhub.user_accounts(id)`; evaluated/owned/assigned Member fields -> `trhub.members(id)`.
- Approved constrained actor_kind for User/System/Service history events, with a real account FK required for User events and NULL actor_user_id for autonomous events.
- Server derives actor identity and timestamps; historical references use ON DELETE RESTRICT.
- Acceptance criteria EPM-251–EPM-262 are approved as design criteria; execution is pending. Actor mapping blocker #9 is CLOSED AS DESIGN. Physical DDL and local verification remain pending; live Supabase remains unchanged.
