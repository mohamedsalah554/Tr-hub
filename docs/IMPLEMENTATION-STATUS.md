# Implementation Status

## Current increment — Organizational position overlap correction
- Inspected the live `trhub.member_positions` constraints and recorded migrations.
- Found that the existing exclusion constraint blocks a member from holding any two distinct positions over overlapping dates.
- Added migration `20261208070805_tr_hub_0011_allow_multiple_distinct_positions_per_member.sql` to scope overlap prevention to the same member and same position.
- The existing leadership-position single-holder trigger from migration 0006 remains in place.
- Applied to the live Supabase project as migration version `20261208070805` (`tr_hub_0011_allow_multiple_distinct_positions_per_member`).
- Verified migration history and confirmed the new exclusion constraint is present on `trhub.member_positions`.
- Ran transactional live-database smoke tests: concurrent distinct positions accepted; multiple committee members accepted; duplicate overlapping same-position assignment rejected; second concurrent leadership holder rejected; a new term after a completed term accepted.
- Test fixtures were rolled back; verified zero test members and assignments remain.
- Added reusable SQL test script at `supabase/tests/organizational-position-overlap.test.sql`.
- Checked existing rows before applying: no duplicate overlapping assignments for the same member and position were found.
- Repository migration filename is aligned with the applied Supabase version.
- Added shared contracts for organizational positions and database/application member-status mapping.
- CI run 29 passed: unit tests, typecheck, and production build.

## Previous increment — Member profile validation
- Added shared validation for member full name, optional member code, phone fields, membership reference, and ISO calendar join date.
- Added normalization that trims text fields and converts empty optional fields to null.
- Added unit tests for valid/invalid names, optional field limits, valid/impossible dates, normalization, and invalid-input rejection.
- Validation is a domain/UI safeguard only. The trusted server must repeat all checks and enforce authorization.

## Verified boundaries
- Member administration remains a mock-data preview in the web app.
- No Supabase connection, live member CRUD, Auth user provisioning, or member-account linking was added.
- No database migration, grant, RLS policy, Auth setting, account, or production data was changed.

## Next implementation sequence
1. Review member fields and organizational positions against the approved detailed data model.
2. Define server-side member APIs and authorization tests.
3. Implement protected backend operations only after RLS and server-side authorization are ready.
4. Connect the preview UI to those protected APIs and add integration tests.


## Current increment — IAM permission audit (read-only review)
- Compared documented role boundaries with live trhub.system_roles, trhub.permissions, and trhub.role_permissions seed data.
- Confirmed four active technical roles and six active permission keys.
- Observed grants: Super Admin has all six seeded keys; System Admin has member manage/view, audit.view, and accounts.manage; Deputy Admin has members.view and audit.view; Member has no direct seeded role permission.
- Flagged Deputy Admin audit access as conflicting with the approved boundary; flagged System Admin audit access for explicit decision; flagged coarse accounts.manage and members.manage keys for decomposition.
- Confirmed user_permissions supports direct user grants; delegation ceiling, expiry, and revocation enforcement need explicit tests.
- Updated permission matrix to reviewed baseline v0.3 and added IAM authorization acceptance test specification.
- No live permissions, RLS policies, database grants, accounts, Auth settings, or Edge Functions were changed.
- Reviewed current Supabase RLS guidance; authenticated status alone is not authorization, and policies must constrain row scope.
- Latest checked CI runs #33–#37 passed before this documentation update.

## Next steps after this review
1. Resolve System Admin narrow audit visibility and member-management boundaries.
2. Confirm Deputy Admin CRUD/publish/approve/archive powers for modules 2–9.
3. Define member record relationships and sensitive-field visibility.
4. Convert acceptance cases into executable authorization tests.
5. Design secure authorization helpers and RLS policies; only then plan permission seed migration.


## IAM decision recorded — audit log access
- Decision confirmed: audit-log access is exclusive to Super Admin. System Admin, Deputy Admin, and Member are denied.
- Updated proposed permission matrix and added explicit acceptance tests IAM-051–IAM-054.
- Live seed currently still contains `audit.view` grants for System Admin and Deputy Admin; these remain unchanged until a tested migration and authorization policies are ready.


## IAM decision recorded — Deputy Admin operational authority
- Approved design: Deputy Admin has full operational authority across modules 2–9, including create, view, update, publish, approve, and archive within committee operational scope.
- Exclusions remain: IAM/account lifecycle, credentials, role/permission administration, session revocation, global settings, audit-log access, and data export.
- Sensitive data remains separately restricted: private evaluation responses, survey respondent identity, restricted documents, and sensitive member fields are not automatically exposed by Deputy Admin operational authority.
- Added acceptance tests IAM-055–IAM-061. Live role-permission seeds and RLS remain unchanged pending executable tests and secure policy implementation.


## IAM decision recorded — Member self-service profile editing
- Approved: each Member can view their own profile and edit their own approved contact details without access to other members' profiles.
- Self-service editing is limited to allowlisted contact/phone fields that exist in the profile model.
- Member ID/code, official membership reference, join date, organizational positions, membership/account status, technical roles, permissions, and other members' data remain protected.
- Official full-name changes go through an authorized administrator, not the ordinary member self-service form.
- Added acceptance tests IAM-062–IAM-067. Enforcement must be server-side; live RLS/grants remain unchanged.


## IAM decision recorded — System Admin delegated technical administration
- Approved: System Admin is responsible for day-to-day technical administration through explicit, granular permissions delegated by Super Admin.
- Delegable operations may include member-profile administration and selected account lifecycle operations (view/create/disable/reset password), each granted separately.
- System Admin cannot create/assign/modify Super Admin authority or exceed its delegation ceiling.
- No audit-log access, data export, session revocation, or security-sensitive/global security settings. Narrow non-security settings require explicit delegation.
- Added acceptance tests IAM-068–IAM-076. Live role grants, RLS, and database grants remain unchanged until executable authorization tests and secure policies are ready.


## IAM increment — granular permission catalog v1.0
- Added `docs/security/PERMISSION-CATALOG-v1.0.md` defining distinct keys for system settings, IAM/member/profile/account/role/session/audit/report operations and modules 2–8.
- Defined module action separation: view/create/update/publish/approve/archive; no action implies another.
- Defined separate sensitive-data permissions for evaluation responses, survey respondent identity, restricted documents, and sensitive member fields.
- Recorded role grant strategy for Super Admin, System Admin, Deputy Admin, and Member, plus mandatory record/field/workflow/delegation/freshness/audit constraints.
- Added acceptance cases IAM-077–IAM-094 for action separation, role scope, sensitive fields, workflow state, and revocation.
- Supabase live schema remains unchanged: no new permission keys seeded, no role grants changed, no RLS policies or Data API grants enabled. The live IAM seed still has six legacy keys pending a tested replacement migration.
- Next: map each operational table to its module and verified relationship scope; then implement executable authorization helper tests before any policy/grant migration.


## IAM increment — Authorization Architecture v1.0
- Added `docs/security/AUTHORIZATION-ARCHITECTURE-v1.0.md` using the inspected live IAM schema and approved Permission Catalog v1.0.
- Defined trusted actor resolution from verified `auth.uid()` to exactly one active `user_accounts.auth_subject`, then server-derived member linkage.
- Defined effective permission resolution from active role grants and revocable direct grants, with delegation ceilings and the missing expiry-column gap documented.
- Defined ordered deny-by-default checks for identity, lifecycle, permission, delegation, row scope, field scope, workflow state, and audit.
- Defined record scopes for Super Admin, System Admin, Deputy Admin, Member, and public survey visitors; public access is limited to published safe survey fields.
- Defined private-schema authorization helper contracts, safe SECURITY DEFINER constraints if needed, and RLS patterns for SELECT/INSERT/UPDATE/DELETE.
- Documented the need for safe views/explicit column allowlists because RLS does not provide column-level security.
- Documented session/JWT binding as unresolved and required before claiming immediate revocation.
- Inspected live schema: 13 IAM tables; all have RLS enabled, no policies or client Data API grants; operational module tables 2–8 are not yet present.
- No migrations, policies, grants, helper functions, Auth settings, Edge Functions, accounts, or live permission assignments were changed.
- Next: resolve the five explicit architecture decisions in the document, then prepare executable helper/RLS tests and table-to-module mapping before implementation.


## IAM decision recorded — account lifecycle access policy
- Approved account statuses and access behavior: `active` = normal protected access according to permissions; `pending` = dedicated first-login password-change flow only; `locked` = temporarily blocked; `disabled` = blocked; `archived` = unavailable for sign-in/protected access while history is retained.
- Account state must be checked server-side on every protected request; pending flow must not authorize ordinary APIs; users cannot self-change account status; transitions are audited.
- Added acceptance tests IAM-095–IAM-103.
- No live account status values, schema, Auth settings, grants, policies, or users were changed in this documentation increment.


## IAM decision recorded — Super Admin singleton
- Exactly one Super Admin account is permitted.
- No ordinary admin, role assignment, direct grant, or self-service flow can create or promote a second Super Admin.
- Recovery must restore access to the existing sole Super Admin identity through a separately designed, strongly verified, audited break-glass process; no replacement/elevation flow is allowed until implemented and tested.
- Added acceptance tests IAM-104–IAM-108.
- Documentation only: no live account, role, schema, policy, grant, or Auth configuration changed.


## IAM decision recorded — permission assignment model for v1
- V1 uses role-based permissions and narrowly scoped administrative delegation only.
- Direct user-to-permission grants are not supported; `user_permissions` must not contribute to effective permissions in v1.
- Any future direct-grant capability requires a separately approved design for expiry, scope, grantor authority, revocation, audit, conflict resolution, and tests.
- Added acceptance tests IAM-109–IAM-113.
- Documentation only: no live permission assignments, schema, policies, grants, or users changed.


## IAM decision recorded — session revocation freshness
- Approved maximum revocation propagation: 60 seconds for protected operations.
- Protected requests must check authoritative server-side account/session/permission state; JWT claims and client state alone are insufficient.
- Protected operations must pass through a trusted server-side gateway; direct client Data API access remains disabled unless equivalent enforcement is proven.
- Authorization/session cache TTL must not exceed 60 seconds; sensitive operations require fresh checks; revocation events should invalidate cache sooner.
- JWT-to-session mapping must be confirmed against current Supabase Auth session claims and mapped to `trhub.user_sessions` before implementation.
- Added acceptance tests IAM-114–IAM-121.
- Documentation only: no live Auth settings, token lifetime, session rows, policies, grants, functions, or users changed.


## Planning & Projects decision — published plans visibility approved
- All committee Members can view published plans and published objectives committee-wide.
- Members cannot view drafts/unpublished plans or objectives under this rule and gain no edit/create/publish/approve/archive authority.
- Internal KPI measurements and measurement history remain excluded from member-wide visibility.
- Linked project/task records keep separate record-scope checks; published plan visibility does not imply access to linked operational records.
- Added Planning & Projects acceptance tests PP-001–PP-006.
- Documentation only; no live RLS policies, grants, schema, or data changed.


## Planning & Projects decision — project team member visibility approved
- Active project team members may view the full non-sensitive project workspace: project details, linked objectives, milestones, progress updates, and deliverables subject to document confidentiality/access rules.
- Membership alone does not grant project administration or blanket edit rights.
- Members do not gain access to other members' assignments/private updates, sensitive evaluations, restricted documents, or unrelated committee records.
- Access is time-bounded by membership start/end/revocation.
- Added acceptance tests PP-007–PP-012. Documentation only; no live RLS policies, grants, schema, or data changed.


## Planning & Projects decision — task assignee permissions approved
- Assigned Members can view task details and permitted linked project context; update only their own assignment status; add execution/progress updates; submit deliverables; and record delay reasons or extension requests.
- Members cannot reassign tasks, edit another member's assignment, change the authoritative due date, delete tasks, or finally close/approve tasks without separate explicit authority/workflow.
- Assignment changes and updates must be actor-attributed and retained; server-side ownership and workflow checks are mandatory.
- Added acceptance tests PP-013–PP-018. Documentation only; no live RLS policies, grants, schema, or data changed.


## Planning & Projects RLS design increment — table-by-table mapping started
- Retrieved the current repository tree and handoff before editing. Confirmed branch `main`, public repository `mohamedsalah554/Tr-hub`, and the previous main head.
- Recovered the approved Master Database Design v1.0 source from the project Library and reconciled its task-context correction: typed `TASK_PROJECT_LINKS`, `TASK_MEETING_LINKS`, and `TASK_PROGRAM_LINKS`; the former polymorphic `TASK_CONTEXT_LINK(context_type, context_id)` is not used.
- Expanded `docs/security/RLS-RECORD-SCOPE-MATRIX-v1.0.md` into a table-by-table design for 19 Planning & Projects entities, covering SELECT/INSERT/UPDATE/DELETE, role scope, safe fields, workflow, membership/assignment validity, audit/history, and cross-table inheritance.
- Added acceptance cases PP-019–PP-045 for KPI isolation, project-team and task-assignee boundaries, typed-link traversal, task updates/history, deliverable/document confidentiality, actor forgery, hard-delete denial, relationship IDOR, and revocation freshness.
- This is documentation/test-specification work only. No SQL policy, helper, grant, module schema, Auth setting, account, user, session, seed, or live Supabase object was changed.
- Existing latest CI before this increment: run #81 completed successfully. New CI must be checked after the documentation commits.
- Remaining: review modules 3–9 in the approved order, extend tests module by module, then consolidate and cross-check the complete RLS matrix before any Physical Database Design or live execution approval.


## Training Management RLS design increment — table-by-table mapping started
- Retrieved the current `main` tree, latest commit, current RLS matrix, acceptance tests, handoff, permission catalog, and authorization architecture before editing.
- Verified GitHub Actions runs #82–#85 all completed successfully before this increment.
- Recovered the approved Training Management logical entity inventory: 18 tables — `TRAINING_PROGRAMS`, `TRAINERS`, `TRAINER_SPECIALTIES`, `TRAINER_QUALIFICATIONS`, `TRAINER_EXPERIENCES`, `TRAINER_CERTIFICATIONS`, `PROGRAM_TRAINERS`, `TRAINING_SESSIONS`, `SESSION_TRAINERS`, `TRAINEES`, `ENROLLMENTS`, `TRAINEE_IMPORT_BATCHES`, `TRAINEE_IMPORT_ROWS`, `ATTENDANCE`, `ATTENDANCE_CORRECTION_LOG`, `PERFORMANCE_EVALUATION_CRITERIA`, `TRAINEE_PERFORMANCE_EVALUATIONS`, and `TRAINEE_PERFORMANCE_SCORES`.
- Added Training Management RLS sections for all 18 tables, including role actions, own/assigned/participating scope, safe fields, document/survey isolation, import PII protection, enrollment constraints, attendance and correction boundaries, and evaluation privacy.
- Preserved: three approved program types; three delivery modes; target audience scoping; six enrollment states and no waitlist; manual registration (individual/bulk); no trainee self-registration/login; attendance values Present/Absent/Late/Excused; Present+Late count and Excused excluded; only Super Admin may correct saved attendance with mandatory reason and immutable before/after log; separate identity-linked session and final evaluations; one optional session survey and separate final survey; certificate tables remain out of scope.
- Added acceptance cases TM-001–TM-045.
- The logical dictionary does not enumerate the literal labels for the six enrollment states or three program types, and does not specify the exact FK target type of the `evaluator` field. These are explicitly carried as Physical Design constraints; no labels or columns were invented.
- This is documentation/test-specification work only. No SQL policy, helper, grant, module schema, Auth setting, account, user, session, seed, or live Supabase object was changed.
- Next module in approved order: Evaluation & Performance Management.


## Evaluation & Performance Management RLS design increment — table-by-table mapping started
- Recovered the approved Evaluation & Performance Management v1.0 logical design from the project Library and confirmed 16 entities: MEMBER_EVALUATION_CRITERIA, MEMBER_EVALUATION_PERIODS, MEMBER_PERFORMANCE_EVALUATIONS, MEMBER_EVALUATION_SCORES, MEMBER_EVALUATION_WEIGHTS, COMMITTEE_PERFORMANCE_INDICATORS, COMMITTEE_KPI_MEASUREMENTS, COMMITTEE_PERFORMANCE_REVIEWS, PROJECT_EVALUATIONS, PROGRAM_EVALUATIONS, IMPACT_MEASUREMENT_PLANS, IMPACT_INDICATORS, IMPACT_MEASUREMENTS, IMPACT_FOLLOW_UPS, ANNUAL_PERFORMANCE_REVIEWS, and PERFORMANCE_RECOMMENDATIONS.
- Added table-by-table RLS record/field scope for all 16 entities in matrix sections 12–15.
- Preserved monthly mandatory Member evaluations; one per Member/period; score 1–10; authorized Administration and Committee Chair evaluate/approve; Members cannot self-evaluate or add comments and see own released/approved result only; reopen requires permission, reason, and prior/new versions; no hard deletion.
- Preserved criterion/weight snapshots and 100% completed weight total; committee KPI/review history; Administration/Chair-only project/program evaluations; impact plans/indicators/measurements/follow-ups; analytical annual review; actionable recommendations with independently authorized task links.
- Added acceptance test specifications EPM-001–EPM-058. These are documented scenarios, not evidence of live database execution.
- Physical Design details still to resolve: actor FK targets, exact lifecycle labels/transitions, typed project/program parent for impact plans, typed recommendation source references, and weighted/final score precision/rounding. No values or schema were invented.
- Documentation/tests only. No live Supabase policies, helpers, grants, schema, Auth settings, users, accounts, sessions, seed, or data were changed.
- Next approved module: Meetings & Approvals.


## Physical database design checkpoint — Evaluation & Performance Management
- Inspected the connected Supabase project read-only: the existing `trhub` schema currently has 13 IAM tables; the 16 EPM core tables are not present. No database objects or data were changed.
- The approved Master Database Design v1.0 specifies that an impact plan may cover a project, a program, or both, using typed `IMPACT_PLAN_PROJECT_LINKS` and `IMPACT_PLAN_PROGRAM_LINKS` relationship tables. Corrected the earlier EPM RLS matrix wording that incorrectly required exactly one parent.
- Added RLS scope for both typed relationship tables and acceptance tests EPM-059–EPM-063. EPM-040 now accepts project-only, program-only, and both; a plan with no linked target is rejected.
- Physical DDL is not yet ready to execute. Remaining items: lifecycle labels/transitions for non-member-evaluation workflows; exact period representation for KPI measurements/reviews; numeric precision for KPI/impact values; approved typed source targets for PERFORMANCE_RECOMMENDATIONS; and final confirmation of owner semantics and actor FK mappings.
- Confirmed member evaluation lifecycle labels available in prior approved discussion: Open, In_Progress, Closed, Reopened. Keep this exact vocabulary for MEMBER_PERFORMANCE_EVALUATIONS; do not extrapolate it to other tables.
- The live project runs PostgreSQL 17.12 and uses the `trhub` schema. New EPM tables must enable RLS and must not receive Data API grants until the reviewed policies and safe projections are ready.
- No migration was applied. No live RLS policies, grants, helper functions, users, Auth settings, or seed records were changed.


## EPM physical-design decision — canonical monthly period approved (2026-12-08)
- User approved `period_id` as the shared relationship for `COMMITTEE_KPI_MEASUREMENTS` and `COMMITTEE_PERFORMANCE_REVIEWS`, both referencing `MEMBER_EVALUATION_PERIODS(id)`.
- Updated the physical-design register and EPM RLS matrix to use the canonical monthly period FK. This is a documentation/design decision only.
- Remaining physical-design blockers: exact lifecycle labels/transitions for other workflows; KPI/impact numeric units and precision plus score rounding; typed source targets for PERFORMANCE_RECOMMENDATIONS; impact-plan/follow-up owner semantics; final cross-module FK target names; transactional minimum-one-link enforcement; immutable correction/version history.
- No migration or live Supabase changes were made.


## EPM physical-design decision — numeric precision approved (2026-12-08)
- User approved KPI/impact targets, snapshots, and actual measurements as `NUMERIC(18,6)`; unit fields define interpretation. Preserve source precision on insert; round only for display/reporting.
- User approved weighted/final member scores as `NUMERIC(5,2)` with two decimal places. Retain criterion scores and applied-weight snapshots; round once at final calculation/storage boundary using PostgreSQL NUMERIC rounding.
- Updated the EPM physical-design register and RLS matrix. This is documentation only; no migration or live Supabase change was made.
- Remaining blockers: lifecycle labels/transitions for non-member-evaluation workflows; unit vocabulary and typed baseline/follow-up schedule; typed source targets for PERFORMANCE_RECOMMENDATIONS; owner semantics; cross-module FK target names; transactional minimum-one-link enforcement; immutable correction/version history.


## EPM physical-design decision — impact ownership approved (2026-12-08)
- User approved that impact measurement plan owners and impact follow-up owners are committee Members.
- Physical mapping recorded: logical `owner` -> `owner_member_id UUID NOT NULL` referencing `trhub.members(id)` with `ON DELETE RESTRICT` in both tables. Ownership does not independently grant access.
- Updated physical-design register, RLS matrix, implementation status, and handoff. Documentation only; no migration or live Supabase changes.
- Superseded by the consolidated EPM lifecycle approval dated 2026-12-08: workflow status/transition vocabulary is CLOSED. Remaining blockers are structural only: typed recommendation source targets, exact cross-module FK targets, transactional minimum-one-link invariant, and immutable correction/version schema.


## EPM physical-design decision — measurement units approved (2026-12-08)
- User approved the initial measurement-unit vocabulary: Count, Percentage, Hours, Days, EGP, Score, Other (with a required custom label).
- Future units may be added through system settings. Physical design uses a supporting `MEASUREMENT_UNITS` catalog; only Super Admin manages it, while System Admin and Deputy Admin can read it. Referenced units are deactivated, never hard-deleted.
- Indicator unit references the catalog; unit changes cannot silently reinterpret historical measurements. Numeric storage remains NUMERIC(18,6). Documentation only; no migration or live Supabase changes.
- Superseded by approved typed baseline/follow-up design and consolidated lifecycle decision (2026-12-08). Remaining blockers: typed recommendation source targets; exact cross-module FK targets; transactional impact-plan minimum-one-link invariant; immutable measurement correction/version schema.


## EPM physical-design decision — baseline and follow-up structure approved (2026-12-08)
- Approved typed baseline storage per impact indicator via supporting table `IMPACT_BASELINE_MEASUREMENTS` (not a new core logical entity): plan_id, indicator_id (must belong to same plan), baseline_value NUMERIC(18,6), measured_at TIMESTAMPTZ, source, optional non-negative sample_size, optional evidence_document_id; unique baseline per plan/indicator. Corrections must follow immutable history rules, not overwrite silently.
- Approved representing logical `followup_schedule` as multiple independent rows in `IMPACT_FOLLOW_UPS`, not JSON/JSONB. Each occurrence has its own planned_at, owner_member_id, findings, status, completed_at, and audit fields.
- Owner designation alone grants no access. EPM baseline/follow-up records remain restricted by the approved role, committee, record, field, and workflow rules.
- Updated physical register, RLS matrix, acceptance tests, and handoff. Documentation only; no live Supabase changes.
- Superseded by consolidated lifecycle approval (2026-12-08). Remaining blockers: typed recommendation source targets; exact cross-module FK targets; transactional impact-plan minimum-one-link invariant; immutable correction/version model.


## EPM physical-design decision — Impact Measurement Plan lifecycle approved (2026-12-08)
- Approved exact `IMPACT_MEASUREMENT_PLANS.status` labels: Draft, Under_Review, Approved, Active, On_Hold, Completed, Cancelled, Archived.
- Approved transitions: Draft -> Under_Review; Under_Review -> Draft/Approved; Approved -> Active/Cancelled; Active -> On_Hold/Completed/Cancelled; On_Hold -> Active/Cancelled; Completed -> Archived; Cancelled -> Archived.
- Completed and Cancelled cannot be reopened by direct status update. Every transition is trusted-workflow-only, actor/time attributed, and status-history preserving; reasons required for return, hold, cancellation, and exceptional administration. No hard delete.
- These statuses apply only to IMPACT_MEASUREMENT_PLANS; other EPM lifecycle vocabularies remain unresolved.
- Updated physical-design register, RLS matrix, acceptance cases, and handoff as documentation only. No Supabase schema, migration, policy, grant, Auth, user, session, or data change.


## EPM physical-design decision — Impact Follow-up lifecycle approved (2026-12-08)
- Approved follow-up states: Scheduled, In_Progress, Completed, Overdue, Cancelled.
- Overdue is derived/display-only when planned_at is in the past and the persisted state is not Completed or Cancelled. Persisted states: Scheduled, In_Progress, Completed, Cancelled. Clients cannot manually set/clear Overdue.
- Allowed persisted transitions: Scheduled -> In_Progress/Cancelled; In_Progress -> Completed/Cancelled. Completed and Cancelled are terminal; exceptional correction needs a separately designed audited workflow. Cancellation requires a reason; completion requires required findings/data; actor/time are server-derived. No hard delete.
- Owner designation alone grants no access; assigned owner may submit only explicitly permitted progress on own follow-up.
- This lifecycle is specific to IMPACT_FOLLOW_UPS and is distinct from the Impact Measurement Plan lifecycle. Documentation only; no live Supabase changes.


## EPM physical-design decision — Impact Measurement lifecycle approved (2026-12-08)
- Approved `IMPACT_MEASUREMENTS` labels: Draft, Submitted, Needs_Correction, Verified, Rejected, Superseded.
- Transitions: Draft -> Submitted; Submitted -> Needs_Correction/Verified/Rejected; Needs_Correction -> Submitted; Verified -> Superseded only after a linked replacement is verified. Rejected and Superseded are terminal; a rejected attempt requires a new record.
- Separation of duties: recorder/submitter cannot verify the same measurement. Only Verified values count in confirmed impact reporting.
- Corrections to Verified measurements create a linked new record; the prior value remains current until replacement verification, then becomes Superseded. Preserve actor/time/reason history; rejection and correction requests require reasons; no hard delete.
- Documentation only. No Supabase schema, migration, RLS, grants, Auth, users, sessions, or data were changed.


## EPM physical-design decision — consolidated lifecycle review approved (2026-12-08)
The user authorized and approved one consolidated review of all remaining EPM lifecycle definitions. The physical-design register and RLS matrix now specify exact states, transition graphs, role boundaries, publication rules, and immutable-history behavior for:
- MEMBER_EVALUATION_PERIODS; MEMBER_PERFORMANCE_EVALUATIONS (retaining its previously confirmed four labels); MEMBER_EVALUATION_CRITERIA (existing is_active boolean only); MEMBER_EVALUATION_SCORES and MEMBER_EVALUATION_WEIGHTS (inherit parent evaluation workflow, no independent status).
- COMMITTEE_PERFORMANCE_INDICATORS; COMMITTEE_KPI_MEASUREMENTS; COMMITTEE_PERFORMANCE_REVIEWS.
- PROJECT_EVALUATIONS; PROGRAM_EVALUATIONS.
- IMPACT_INDICATORS; ANNUAL_PERFORMANCE_REVIEWS; PERFORMANCE_RECOMMENDATIONS.
- Previously approved IMPACT_MEASUREMENT_PLANS, IMPACT_FOLLOW_UPS, and IMPACT_MEASUREMENTS remain unchanged.
- Overdue is derived/display-only for follow-ups and recommendations. Approval is distinct from publication. Corrections to approved measurements/evaluations use linked replacement versions; no silent overwrite or hard delete.
- Added consolidated acceptance coverage EPM-119 through EPM-172.
- This closes the EPM lifecycle vocabulary blocker. Remaining blockers are structural/physical: typed recommendation source targets, exact cross-module FK names, transactional minimum-one-impact-plan-link enforcement, immutable correction/version tables/events, and final actor FK mapping.
- Documentation only. No Supabase schema, migration, RLS, grants, Auth, users, sessions, or data were changed.


## EPM physical-design decision — Immutable History & Versioning approved (2026-12-08)
- Approved three-layer model: live business records; immutable version snapshots; append-only workflow history.
- Approved four supporting tables: `EPM_RECORD_HISTORY`, `EPM_RECORD_VERSIONS`, `EPM_CORRECTION_LINKS`, `EPM_EVALUATION_VERSION_DETAILS`.
- History and version subjects use exactly one real typed FK to one of the 17 EPM entities; no unconstrained `entity_type/entity_id` polymorphic IDs. Exact physical target names must be confirmed before DDL.
- Snapshots are schema-versioned JSONB with deterministic server-computed SHA-256 content hashes; snapshots and event rows are immutable. Each versioned business row carries `version_chain_id`; correction replacements share the chain but are new business rows where the workflow requires replacement.
- Correction links point to prior/replacement version rows. Same-chain/same-record-family checks, no branching current replacement, and application only after replacement approval/verification are enforced by trusted transactional workflow.
- Member-evaluation version details are normalized by evaluation version and criterion; weights total 100.00 at completion.
- Direct client writes/deletes are denied. RLS mirrors exact source-record access. Corrections, snapshots, history, and state changes are atomic; concurrency must serialize.
- Added acceptance cases EPM-173 through EPM-207.
- Remaining prerequisites before DDL: exact physical EPM target table names and actor FK; canonical snapshot serialization/hash helper and pgcrypto availability; per-record snapshot allowlists/redaction; per-workflow current-row uniqueness rules; local RLS/concurrency tests. No live Supabase changes.


## EPM physical-design decision — PERFORMANCE_RECOMMENDATIONS source mapping approved (2026-12-08)
- Approved five allowed typed source kinds: Member Performance Evaluation (source must be Closed); Committee Performance Review (Approved); Project Evaluation (Approved); Program Evaluation (Approved); Annual Performance Review (Approved or Published).
- Physical shape: five nullable typed FK columns with exactly one populated; source kind is derived, not a separately writable polymorphic `source_type/source_id` pair.
- Source FKs use ON DELETE RESTRICT and partial lookup indexes; multiple recommendations may reference one source. Source reference is immutable after creation; incorrect source requires reasoned cancellation and a new recommendation.
- linked_task_id remains separate from source lineage. Source visibility, task assignment, and recommendation permissions remain independent.
- RLS independently validates source and recommendation scope; source-use permission is required in addition to recommendation-create permission. Restricted member evaluation details must never leak through recommendation metadata.
- Added acceptance cases EPM-208 through EPM-225.
- Blocker #4 (typed recommendation sources) is CLOSED AS DESIGN. Exact cross-module physical names and local DDL/RLS/workflow tests remain prerequisites. No live Supabase changes.


## EPM cross-module FK target mapping — 2026-12-08
- Mapped exact logical FK targets using the approved entity inventories and database-wide PK convention: `PROJECTS(id)`, `TASKS(id)`, `TRAINING_PROGRAMS(id)`, and `DOCUMENTS(id)`, all UUID primary keys in schema `trhub`.
- Applied target mapping to Project Evaluations, Program Evaluations, Impact Plan project/program link tables, Impact Measurement evidence, and Recommendation linked tasks.
- Clarified independent RLS: FK existence and project/team/training/document/task visibility never imply EPM record access.
- Added acceptance cases EPM-226 through EPM-236.
- This closes the logical target-name discovery gap only. Parent physical DDL/migration order, actor FK mapping, transactional minimum-one-link enforcement, and local RLS/integrity tests remain outstanding. No live Supabase changes.


## EPM decision — Impact Plan minimum-one link enforcement approved (2026-12-08)
- Approved PostgreSQL `DEFERRABLE INITIALLY DEFERRED` constraint triggers as the authoritative mechanism ensuring every persisted impact plan has at least one typed project and/or program link at transaction commit.
- Project-only, program-only, and both are valid. A zero-link plan cannot commit. Deleting one of multiple links is allowed; deleting/reassigning the final link is rejected unless another valid link remains by commit.
- Validation covers plan writes and both link tables' INSERT/UPDATE/DELETE, validates old/new plan IDs, same-committee scope, and serializes per plan to prevent concurrent final-link removal races.
- Internal trigger helpers must be server-owned, use a pinned safe search_path, and not be client-callable. RLS/workflow permissions remain independently enforced.
- Added acceptance cases EPM-237 through EPM-250. These are test specifications, not executed test results.
- Structural design blocker #7 is CLOSED AS DESIGN. Trigger DDL, migration, security review, and local integrity/concurrency tests remain. No live Supabase changes.


## EPM actor identity mapping — APPROVED (2026-12-08)
- Read-only inspection of existing IAM confirms technical actor identity uses `trhub.user_accounts(id)`, while business Member identity uses `trhub.members(id)`.
- Approved all human actor FKs (evaluator, preparer, approver, recorder, verifier, publisher, audit actors) -> `user_accounts(id)`; evaluated Member, owner, assignee, and recipient -> `members(id)`.
- Approved explicit constrained `actor_kind` for append-only history events so autonomous System/Service events do not require fake user accounts; User events require a real account FK.
- Actor IDs/timestamps are server-controlled; historical references use ON DELETE RESTRICT.
- Acceptance criteria EPM-251–EPM-262 are approved as design criteria; execution remains pending. Blocker #9 is CLOSED AS DESIGN. Physical DDL/local verification remain pending; no live Supabase changes.


## Full physical-design readiness review — 2026-12-08
- Added `docs/database/PHYSICAL-DESIGN-READINESS-REVIEW-2026-12-08.md` after a repository audit and read-only inspection of live Supabase catalogs.
- Verified PostgreSQL 17.12; 13 IAM tables with RLS enabled; zero RLS policies and zero anon/authenticated table grants; 30 FKs, 86 CHECK constraints, 58 indexes, zero unindexed FK columns, 8 triggers, and 3 routines in the current schema.
- Confirmed no EPM tables or operational parent tables (projects, tasks, training_programs, documents) exist in the live schema.
- Confirmed live migration history has versions 0002–0011 while the repository currently contains only the 0011 SQL source. Recovery/verification of migration sources 0002–0010 is a blocking prerequisite.
- Corrected the stale 0011 migration filename reference in this status file.
- Reconciled stale EPM physical-register statements for approved baseline/follow-up representation, lifecycle, typed recommendation sources, minimum-one-link invariant, and actor_kind history behavior.
- EPM-001–EPM-262 remain documented acceptance criteria; no EPM SQL migrations or executable EPM RLS/integrity test suite exist yet.
- Readiness decision: NOT READY for executable full-system DDL or live migration. Major design decisions remain approved; missing cross-module physical dictionaries, parent DDL, complete migration source history, EPM field-level dictionary, trusted workflows/triggers, RLS/projections, and executable tests must be completed first.
- This review was documentation and read-only inspection only. No live Supabase schema, policies, grants, functions, triggers, Auth settings, accounts, or application data were changed.


## Physical Implementation Plan v1.0 — 2026-12-08
- Added `docs/database/PHYSICAL-IMPLEMENTATION-PLAN-v1.0.md`.
- Defined implementation gates G0–G8: migration provenance, approved logical source catalog, physical dictionaries, dependency graph, constraints/indexes, trusted workflows/history, RLS/privacy, executable tests/CI, and separate deployment approval.
- G0 is BLOCKED: live migration ledger contains versions 0002–0011, while the repository contains only the 0011 SQL source. Exact source files 0002–0010 must be recovered and verified before any new migration is created.
- G1 is BLOCKED: detailed approved Master Database Design v1.0 inventories for all nine modules must be restored to source control; Database Overview is only a summary.
- Proposed module order is explicitly provisional until the complete FK graph is derived.
- No DDL, migration, or live Supabase change was performed.


## Logical source catalog — 2026-12-08
- Added `docs/database/LOGICAL-SOURCE-CATALOG-v1.0.md` as a traceability register for the approved nine-module Master Database Design v1.0.
- Recorded the verified 13-table live IAM baseline, the recovered 16-entity Planning & Projects inventory, the 16 approved EPM core entities, and approved EPM supporting structures/invariants.
- Recorded Training Management's approved 18-table scope without inventing unavailable exact names; Modules 5–9 are explicitly marked for original inventory recovery.
- Confirmed G1 remains BLOCKED pending recovery/reconciliation of the original detailed inventories for all nine groups. This catalog is not a replacement for the approved detailed source.
- G0 remains BLOCKED for exact migration SQL sources 0002–0010.
- No SQL migration or Supabase live change was made.


## Physical design increment — IAM and Planning & Projects (2026-12-08)
- Read-only queried live PostgreSQL catalogs for all 13 IAM tables, column types/nullability/defaults, constraints, FKs, and indexes.
- Added `docs/database/physical-design/IAM-v1.0-PHYSICAL-DATA-DICTIONARY.md` with the observed 13-table dictionary, constraints/index summary, FK map, security findings, and explicit unresolved provenance/delegation items.
- Added `docs/database/physical-design/PLANNING-PROJECTS-v1.0-PHYSICAL-DESIGN-REGISTER.md` preserving the approved 16-entity inventory and confirmed cross-module contracts while marking missing field-level source details as blocked (no invented columns).
- EPM remains documented in its existing detailed physical-design register; no EPM DDL was generated.
- Indexed the physical-design registers from `docs/database/OVERVIEW.md`.
- G2 progress: IAM live-schema dictionary documented; EPM physical-design register available; Planning & Projects inventory scaffold documented. Full G2 remains BLOCKED until original logical field/relationship sources are recovered and all nine modules are reconciled.
- G0 remains BLOCKED: exact applied migration SQL sources 0002–0010 are not present in the repository.
- G1 remains BLOCKED: canonical detailed logical source for all nine modules is not yet restored.
- All database inspection was read-only. No SQL migration, DDL, policy, grant, helper, Auth, user, or data change was made in Supabase.


## EPM physical dictionary and dependency audit — 2026-12-08
- Added `docs/database/physical-design/EPM-v1.0-PHYSICAL-DATA-DICTIONARY-AND-DEPENDENCY-AUDIT.md`.
- Consolidated the approved 16 core EPM entities, known logical field inventory, confirmed numeric/identity mappings, eight supporting structures, five typed recommendation source FKs, 17 typed history/version subject references, lifecycle summary, integrity requirements, and parent-first dependency graph.
- Marked unresolved nullability/defaults, actor/audit field naming, project/program evaluation scales, KPI revision uniqueness, and annual review inputs as explicit DDL blockers rather than guessing.
- EPM is not ready for migration generation/application. Parent module DDL, G0 migration provenance, full source reconciliation, and executable local tests remain outstanding.
- Documentation only; no Supabase live changes.


## Database baseline recovery path — 2026-12-08
- User approved the baseline strategy as the fallback if exact applied migration sources 0002–0010 cannot be recovered.
- Added `docs/database/BASELINE-RECOVERY-PLAN-v1.0.md` defining a project-owned `trhub` schema-only baseline, strict exclusion of Supabase-managed schemas/data, catalog extraction requirements, clean-room verification, and separate ledger reconciliation gates.
- The live database was inspected read-only. Current observed state: PostgreSQL 17.12; 13 project-owned IAM tables; RLS enabled on all 13; no policies found; project-owned IAM routines/triggers documented in the plan. The wider platform schemas are explicitly excluded from the project baseline.
- The baseline is NOT yet executable or approved for deployment. Exact catalog extraction, baseline SQL authoring, clean local rebuild, schema fingerprint comparison, and disposable-clone ledger reconciliation remain NOT RUN / BLOCKED.
- No live Supabase DDL, policies, grants, routines, triggers, Auth settings, accounts, migration ledger, or data were changed.


## Catalog-derived baseline snapshot — 2026-12-08
- Extracted the current `trhub` schema from PostgreSQL catalogs using separate per-object catalog queries to avoid join fan-out/duplicate DDL.
- Added `supabase/baselines/trhub_schema_baseline_v1.sql` and `supabase/baselines/README.md`. The snapshot is intentionally outside `supabase/migrations/` and is explicitly not a recovered historical migration sequence.
- Captured and statically verified: 13 tables; 69 constraints (13 PK, 9 UNIQUE, 16 CHECK, 30 FK, 1 EXCLUDE); 35 non-constraint indexes (58 total including constraint-backed indexes); 3 trigger functions; 6 user-defined triggers; RLS enabled on all 13 tables; zero policies; zero API-role table grants at inspection time.
- The baseline includes only project-owned `trhub` objects and the required `pgcrypto`, `citext`, and `btree_gist` extension dependencies. It excludes Supabase-managed schemas, production records, Auth users, secrets, and session data.
- Re-fetched the committed SQL and README from GitHub and checked object counts and guardrails. GitHub file persistence verified.
- NOT YET TESTED: SQL parser/application against a clean local Supabase database, normalized catalog fingerprint comparison, behavioral tests, and existing-ledger reconciliation. The baseline is not approved for live deployment.
- Supabase inspection remained read-only; no live DDL, policies, grants, functions, triggers, Auth settings, accounts, migration ledger, or data were changed.


## Clean-room baseline verification — 2026-12-08
- Added GitHub Actions workflow `.github/workflows/baseline-verification.yml`, running on main updates and pull requests touching baseline/test assets.
- Added catalog assertions and behavioral SQL tests under `supabase/tests/baseline/`.
- The first clean-room run exposed FK ordering (foreign keys were attempted before referenced primary keys); the baseline was corrected to create all non-FK constraints before FKs.
- The next run exposed missing statement terminators on catalog-extracted function definitions; all three function statements were corrected.
- Behavioral tests then exposed an incorrect expected SQLSTATE in the test harness. The test was corrected to expect the trigger's actual exclusion SQLSTATE and isolate the range-exclusion test from the single-holder trigger.
- Final run **PASSED** on disposable PostgreSQL 17.12: [GitHub Actions run #48058987386](https://github.com/mohamedsalah554/Tr-hub/actions/runs/48058987386).
- Passed checks: baseline application; 13 tables; 69 constraints; 35 non-constraint indexes; 3 functions; 6 triggers; RLS on 13/13; zero policies; API-role schema/table access denied; single-holder trigger; date exclusion; updated_at trigger; audit UPDATE/DELETE rejection.
- This is a PostgreSQL clean-room test with Supabase API role names and required extensions, not a full Supabase local stack. Auth/platform behavior and migration-ledger reconciliation remain untested.
- The live Supabase project remained untouched.



## Full Supabase local-stack baseline verification — 2026-12-08
- Added `.github/workflows/supabase-local-baseline.yml` to test the catalog-derived IAM baseline inside a disposable full Supabase local stack.
- GitHub Actions run [#48060692030](https://github.com/mohamedsalah554/Tr-hub/actions/runs/48060692030) completed with conclusion **success**. All steps passed, including Supabase CLI installation, isolated workspace creation, full stack startup, service/schema/role availability checks, baseline application, catalog/fail-closed security assertions, behavioral constraint/trigger tests, and stack shutdown.
- This confirms the baseline can be applied and its assertions pass with the local Supabase platform services, managed schemas, and standard API roles present.
- It does not execute or reconcile historical migrations 0002–0010, verify the migration ledger, test Auth sign-in/session flows or Edge Functions, or establish production deployment readiness.
- No live Supabase schema, policies, grants, helpers, Auth settings, users, sessions, production data, or migration ledger were changed.


## Migration provenance and baseline adoption plan — 2026-12-08
- Added and verified `docs/database/MIGRATION-PROVENANCE-AND-BASELINE-ADOPTION-PLAN-v1.0.md`.
- Confirmed the live project ledger contains applied migrations 0002–0011, while the repository contains only the SQL source for 0011. Repository branches, PRs, artifacts, and migration-directory history did not provide trusted SQL for 0002–0010.
- The plan defines separate controlled paths for the already-provisioned live project and clean/new environments. Existing production must validate the current schema rather than replay the baseline; new environments must use a deterministic bootstrap path and must not claim historical replay.
- Mandatory gates include a verified provider-managed backup/recovery point, complete live-vs-baseline catalog diff, tested clean bootstrap, validate-only forward adoption migration, drift rejection, ledger assertions, and application/security regression tests.
- Current status: **BASELINE VERIFIED LOCALLY; PRODUCTION ADOPTION NOT READY**. No live database writes, migration-ledger edits, backup changes, or Auth changes were performed.


## Live schema fingerprint & adoption preflight — 2026-12-08
- Re-read the live Supabase project and migration ledger; all ten applied migration records (0002–0011) remain present and unchanged.
- Ran read-only catalog inventory against the live `trhub` schema: 13 tables, 122 columns, 69 constraints, 35 non-constraint indexes, 3 functions, 6 user triggers, RLS enabled on all 13 tables, zero policies, and zero API-role table grants. Required `pgcrypto`, `citext`, and `btree_gist` extensions are installed in `extensions`.
- Verified the expected 13-table name inventory and routine/trigger names against the committed catalog-derived baseline. This is an inventory/count match, not yet a byte-for-byte definition fingerprint of all defaults, expressions, function bodies, ACLs, and extension metadata.
- Observed IAM seed counts: 4 system roles, 6 permissions, 12 role-permission links; members, user_accounts, and user_roles currently contain zero rows. Other project/platform data was not declared empty.
- Added read-only preflight SQL at `supabase/tests/baseline/adoption_preflight.sql`. Updated the disposable full Supabase workflow to run it and to prove that an unexpected extra table is rejected. CI run is pending verification.
- Backup gate remains BLOCKED: the connected Supabase tools do not expose backup inventory/restore verification. No backup point or restore test was claimed. User must verify via Dashboard → Database → Backups or Management API, then test restore to an isolated project before live adoption.
- No live DDL, grants, policies, functions, triggers, Auth changes, data changes, or migration-ledger edits were made.
- Current status: **LIVE INVENTORY MATCHES BASELINE COUNTS; EXACT FINGERPRINT AND RECOVERY PROOF PENDING; PRODUCTION ADOPTION NOT READY**.


## Existing-project continuation decision — 2026-12-08
- User chose to continue using the existing Supabase project rdukbgwaxfrjqnhvnhvi; no new project or development branch will be created.
- User explicitly stated that loss of the existing project data would not prevent rebuilding if needed. Backup verification is therefore no longer an administrative blocker for continuing the work. This does not justify avoidable destructive operations; implementation remains forward-only/additive where possible.
- Full disposable Supabase local-stack workflow #48062855220 (https://github.com/mohamedsalah554/Tr-hub/actions/runs/48062855220) completed successfully. Baseline application, catalog/security assertions, adoption preflight, drift rejection, behavior tests, and stack shutdown all passed.
- Executed the read-only adoption preflight against the existing live project; result: ADOPTION_PREFLIGHT_PASS.
- Rechecked the live migration ledger: versions 0002–0011 remain present. No historical ledger rows were fabricated or changed.
- These checks made no live schema, policy, grant, Auth, or data changes.
- Continue implementation on the existing project. Do not replay the baseline against existing IAM objects. Preserve IAM seed data and fail-closed RLS. Operational-module migrations remain gated by complete approved physical dictionaries, cross-module dependencies, trusted workflows, RLS/projections, migration provenance handling, and executable tests.
- Current status: **EXISTING PROJECT RETAINED; LIVE BASELINE PREFLIGHT PASSED; FULL LOCAL SUPABASE BASELINE TEST PASSED; OPERATIONAL DDL NOT YET READY**.


## Physical-design continuation — source reconciliation increment (2026-12-08)
- Recovered the original Library design artifacts and reconciled the approved entity inventories across all nine modules.
- Added `docs/database/physical-design/PLANNING-PROJECTS-v1.0-PHYSICAL-DATA-DICTIONARY.md`: source-confirmed core fields for the approved 16 logical Planning & Projects entities and the 19-table physical mapping (three typed task-context link tables plus assignment-level history).
- Added `docs/database/physical-design/TRAINING-MANAGEMENT-v1.0-PHYSICAL-DATA-DICTIONARY.md`: all 18 approved Training entities, source fields, dependencies, invariants, and unresolved physical details.
- Added `docs/database/physical-design/MODULES-5-9-SOURCE-RECONCILIATION-v1.0.md`: detailed inventories and source field/type proposals for Meetings & Approvals (9), Documents (8), Communication & Notifications (9 new tables, reusing IAM NOTIFICATIONS), Surveys (11), and Reports & Analytics (7).
- Added `docs/database/physical-design/CROSS-MODULE-DEPENDENCY-GRAPH-v1.0.md`: source-derived FK edges, circular-reference handling, provisional migration batches, and cross-module security invariants.
- Updated `docs/database/LOGICAL-SOURCE-CATALOG-v1.0.md` and `docs/database/PHYSICAL-IMPLEMENTATION-PLAN-v1.0.md`: G1 entity inventory is closed; G2 physical dictionaries and G3 final dependency ordering remain in progress.
- EPM remains documented in `docs/database/physical-design/EPM-v1.0-PHYSICAL-DATA-DICTIONARY-AND-DEPENDENCY-AUDIT.md` with 16 core entities and supporting typed structures.
- No live Supabase DDL, migration, RLS policy, grant, Auth setting, account, or data change was performed. No migration 0012 was created or applied.
- G0 remains blocked: exact historical migration SQL sources 0002–0010 are still absent and must not be reconstructed from names.
- Next physical-design work: close remaining P&P/Training field gaps; reconcile IAM logical fields to the live catalog; resolve module 5–9 workflow gaps; finalize per-table actor/audit, FK delete, retention, and RLS matrices; then generate isolated executable tests.


## Authorization design increment — modules 3–9 RLS scope matrix (2026-12-08)
- Added `docs/security/RLS-RECORD-SCOPE-MATRIX-MODULES-3-9-v1.0.md` covering Training, EPM, Meetings & Approvals, Documents, Communication & Notifications, Surveys, and Reports & Analytics.
- Recorded role boundaries for Super Admin, delegated System Admin, Deputy Admin, Member, external trainee/recipient, and public visitor.
- Added table-family scope rules for private evaluation data, attendance corrections, document confidentiality/version access, message/channel membership, anonymous survey isolation, invitation tokens, report execution, and Super Admin-only export.
- Updated the Physical Implementation Plan: G6 authorization/privacy design is in progress; the new matrix is not policy SQL and does not enable any client access.
- No live RLS policy, grant, helper function, Auth setting, account, or data was changed.


## Migration provenance recovery — original SQL restored (2026-12-08)
- Found the exact SQL bodies for applied migrations 0002–0011 in the live project's `supabase_migrations.schema_migrations.statements` arrays using read-only SQL inspection.
- Recovered migrations 0002–0010 and restored their original timestamps and names under `supabase/migrations/`. Existing migration 0011 was retained unchanged.
- Verified the SQL character counts for 0002–0010 against the stored statement lengths (repository files differ only by the final newline); all ten migration files were fetched back from GitHub and confirmed present.
- Updated `docs/database/MIGRATION-PROVENANCE-AND-BASELINE-ADOPTION-PLAN-v1.0.md` and `docs/database/PHYSICAL-IMPLEMENTATION-PLAN-v1.0.md`: G0 source recovery is closed; clean bootstrap/replay and CLI history alignment remain.
- Re-ran the live read-only adoption preflight: `ADOPTION_PREFLIGHT_PASS`.
- No production DDL, data, Auth, grants, RLS policies, or migration-ledger rows were changed. No `migration repair` or `db push` was run against production.
- Remaining technical caveat: repository history begins at migration 0002; the initial 0001/base schema is represented by the verified baseline bootstrap. The combined bootstrap + 0002–0011 replay must be proven on a disposable local Supabase stack before treating the migration chain as fully reproducible.
