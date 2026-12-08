# TR Hub — Logical Source Catalog v1.0
**Prepared:** 2026-12-08  
**Repository:** `mohamedsalah554/Tr-hub`  
**Status:** Reconciliation register; approved design is preserved. This file is not a new approval and does not authorize DDL or live changes.

## 1. Purpose and source hierarchy
This catalog establishes one traceable index for the previously approved Master Database Design v1.0. It distinguishes:
- **Verified source:** exact entity/table names present in repository files or verified live schema.
- **Recovered approved decision:** decision explicitly approved in prior project work and retained in project handoff/context.
- **Inventory gap:** detailed original entity/field inventory is not currently present in the repository and must be recovered from the original approved design artifact. A gap is not permission to invent or redesign.

The approved nine functional groups remain approved. Any design change after Master Database Design v1.0 is a Change Request. This catalog does not reopen accepted decisions.

## 2. Nine-module register

| # | Functional group | Current source status | Catalog status |
|---:|---|---|---|
| 1 | Identity & Access Management (IAM) | Live schema and repository security documents available | Baseline entities verified; detailed logical source reconciliation pending |
| 2 | Planning & Projects | Approved inventory recovered in prior project work | 16 named entities recorded; detailed field dictionary pending |
| 3 | Training Management | Approved group and high-level scope recovered; exact 18-table list unavailable | Inventory gap; no guessed table names |
| 4 | Evaluation & Performance Management (EPM) | Approved 16 core entities and detailed physical decisions retained | Core entity inventory recorded; supporting structures separately identified |
| 5 | Meetings & Approvals | Approved as part of nine groups; exact inventory unavailable | Inventory gap |
| 6 | Documents Management | Approved as part of nine groups; exact inventory unavailable | Inventory gap |
| 7 | Communication & Notifications | Approved as part of nine groups; exact inventory unavailable | Inventory gap |
| 8 | Surveys Management | Approved as part of nine groups; exact inventory unavailable | Inventory gap |
| 9 | Reports & Analytics | Approved as part of nine groups; exact inventory unavailable | Inventory gap |

## 3. Module 1 — Identity & Access Management

### 3.1 Verified live tables
The read-only live audit on 2026-12-08 found these 13 tables in schema `trhub`:
1. `members`
2. `user_accounts`
3. `system_roles`
4. `permissions`
5. `user_roles`
6. `role_permissions`
7. `user_permissions`
8. `organizational_positions`
9. `member_positions`
10. `password_reset_log`
11. `audit_log`
12. `user_sessions`
13. `login_attempts`

All 13 currently have RLS enabled. The live audit found zero RLS policies and zero anon/authenticated direct table grants. Preserve this deny-by-default baseline until trusted authorization helpers, safe projections, policies, and executable tests are ready.

### 3.2 Approved security and identity contracts
- Authentication is not authorization; verified Auth subject must resolve to exactly one active internal `user_accounts` record.
- Human actor identity references `trhub.user_accounts(id)`; business Member identity references `trhub.members(id)`. These identifiers are not interchangeable.
- Super Admin is the sole global authority.
- System Admin has only explicitly delegated granular technical permissions and cannot exceed the delegation ceiling.
- Deputy Admin has broad operational authority in committee scope across modules 2–9, excluding IAM lifecycle, credentials, role/permission administration, session revocation, global settings, audit, export, and sensitive data by implication.
- Member access is personal/assigned/participating/shared only, with approved published-plan read exceptions.
- Public access is isolated to published public survey safe fields only.
- Permission keys follow `<domain>.<resource>.<action>`; view/create/update/publish/approve/archive remain distinct actions.
- No hard-delete capability is implied; archive/status workflows preserve history.

### 3.3 Authoritative repository references
- `docs/security/AUTHORIZATION-ARCHITECTURE-v1.0.md`
- `docs/security/PERMISSION-CATALOG-v1.0.md`
- `docs/security/RLS-RECORD-SCOPE-MATRIX-v1.0.md`
- `docs/security/AUTH-IMPLEMENTATION-CONTRACT.md`

## 4. Module 2 — Planning & Projects

### 4.0 Source recovery checkpoint — 2026-12-08
The original Library files `TR_Hub_Unified_ERD_Data_Dictionary_v0.9.docx` and `TR_Hub_Master_Database_Design_v1.0_Review_Draft.docx` were recovered. The v0.9 source provides core field summaries for the 16 logical entities; the v1.0 conflict-resolution decisions specify typed task-context links and distinct task/assignment status histories. The reconciled physical mapping is 19 tables while the approved logical inventory remains 16. Full reconciliation and gaps are recorded in `docs/database/physical-design/PLANNING-PROJECTS-SOURCE-RECONCILIATION-v1.0.md`.

### 4.1 Approved entity inventory (16)
The latest corrected approved inventory is:
1. `PLANS`
2. `PLAN_OBJECTIVES`
3. `OBJECTIVE_KPIS`
4. `KPI_MEASUREMENTS`
5. `PROJECTS`
6. `PROJECT_PLAN_LINKS`
7. `PROJECT_OBJECTIVES`
8. `PROJECT_TEAM_MEMBERSHIPS`
9. `PROJECT_MILESTONES`
10. `PROJECT_UPDATES`
11. `PROJECT_DELIVERABLES`
12. `TASKS`
13. `TASK_ASSIGNMENTS`
14. `TASK_CONTEXT_LINK`
15. `TASK_UPDATES`
16. `TASK_STATUS_HISTORY`

This 16-entity list supersedes an earlier provisional count/list. Do not restore the earlier 19-table draft.

### 4.2 Approved structural decisions retained
- Plans support Annual, Quarterly, and Monthly levels in a hierarchy.
- Projects can link to multiple plans and multiple objectives.
- Projects support multiple team memberships.
- Tasks are centrally managed; task assignment is represented independently from task context.
- Tasks may relate to project/meeting/program contexts; the approved later physical mapping uses explicit link tables where required and does not infer access from a link.
- The precise final physical mapping and field-level dictionary must be reconciled with the approved detailed source before DDL.

### 4.3 Acceptance reference
Planning & Projects acceptance cases PP-001–PP-045 were recorded in prior project work. They are acceptance criteria, not evidence of executed tests.

## 5. Module 3 — Training Management

### 5.1 Recovered approved 18-entity inventory
The original `TR_Hub_Unified_ERD_Data_Dictionary_v0.9.docx` was recovered. Its Training Management section explicitly labels the group v1.0 approved and lists these 18 entities:

1. `TRAINING_PROGRAMS`
2. `TRAINERS`
3. `TRAINER_SPECIALTIES`
4. `TRAINER_QUALIFICATIONS`
5. `TRAINER_EXPERIENCES`
6. `TRAINER_CERTIFICATIONS`
7. `PROGRAM_TRAINERS`
8. `TRAINING_SESSIONS`
9. `SESSION_TRAINERS`
10. `TRAINEES`
11. `ENROLLMENTS`
12. `TRAINEE_IMPORT_BATCHES`
13. `TRAINEE_IMPORT_ROWS`
14. `ATTENDANCE`
15. `ATTENDANCE_CORRECTION_LOG`
16. `PERFORMANCE_EVALUATION_CRITERIA`
17. `TRAINEE_PERFORMANCE_EVALUATIONS`
18. `TRAINEE_PERFORMANCE_SCORES`

### 5.2 Recovered approved decisions
- Trainees are separate from committee members and internal user accounts; external trainees do not receive login accounts.
- A committee member may be linked to a trainee record through nullable unique `member_id`.
- Internal trainers link to a member; external trainers do not require accounts.
- A program supports Committee_Members, Entity_Members, or External audience categories and In_Person, Online, or Hybrid delivery modes.
- Session delivery mode is independent of the parent program's mode.
- Program enrollment and session attendance are separate records; unique enrollment per trainee/program and unique attendance per trainee/session.
- Enrollment states and the exact evaluator-field mapping must be preserved from the approved detailed source/decision records; do not invent or merge states.
- Attendance corrections require a reason and are restricted to Super Admin.
- Evaluation results and evaluator-private notes are distinct; participation does not grant access to restricted evaluation records.

### 5.3 Physical-design status
The 18-entity inventory and source core fields have been transcribed into `docs/database/physical-design/TRAINING-MANAGEMENT-v1.0-PHYSICAL-DATA-DICTIONARY.md`. It records typed dependencies, approved behavior, constraints/test requirements, and unresolved physical decisions. Exact enrollment states, full nullability/defaults, audit fields, RLS and executable tests remain open. Do not generate DDL from the logical summary alone.

## 6. Module 4 — Evaluation & Performance Management

### 6.1 Approved core entities (16)
1. `MEMBER_EVALUATION_CRITERIA`
2. `MEMBER_EVALUATION_PERIODS`
3. `MEMBER_PERFORMANCE_EVALUATIONS`
4. `MEMBER_EVALUATION_SCORES`
5. `MEMBER_EVALUATION_WEIGHTS`
6. `COMMITTEE_PERFORMANCE_INDICATORS`
7. `COMMITTEE_KPI_MEASUREMENTS`
8. `COMMITTEE_PERFORMANCE_REVIEWS`
9. `PROJECT_EVALUATIONS`
10. `PROGRAM_EVALUATIONS`
11. `IMPACT_MEASUREMENT_PLANS`
12. `IMPACT_INDICATORS`
13. `IMPACT_MEASUREMENTS`
14. `IMPACT_FOLLOW_UPS`
15. `ANNUAL_PERFORMANCE_REVIEWS`
16. `PERFORMANCE_RECOMMENDATIONS`

### 6.2 Approved supporting structures (not extra core entities)
- `IMPACT_BASELINE_MEASUREMENTS`
- `IMPACT_PLAN_PROJECT_LINKS`
- `IMPACT_PLAN_PROGRAM_LINKS`
- `MEASUREMENT_UNITS`
- `EPM_RECORD_HISTORY`
- `EPM_RECORD_VERSIONS`
- `EPM_CORRECTION_LINKS`
- `EPM_EVALUATION_VERSION_DETAILS`

The four EPM history/version tables implement the approved three-layer architecture: live business rows, immutable content snapshots, and append-only workflow/event history. Typed subject references use real FKs; no unconstrained polymorphic `entity_type + entity_id`.

### 6.3 Approved physical and workflow invariants
- Values/targets/snapshots/actuals use `NUMERIC(18,6)`; weighted/final member scores use `NUMERIC(5,2)`; criterion score is integer 1–10; weights are 0–100 and completed evaluation weights total exactly 100.00 at transaction boundary.
- Measurement units begin with COUNT, PERCENTAGE, HOURS, DAYS, EGP, SCORE, OTHER; OTHER requires a custom label. Super Admin alone manages the unit catalog.
- Baseline is typed and stored per plan/indicator in `IMPACT_BASELINE_MEASUREMENTS`; no silent overwrite.
- Each follow-up occurrence is a separate `IMPACT_FOLLOW_UPS` row; no JSON schedule and no one-row-per-plan restriction.
- Impact plans require at least one valid project or program link at transaction commit, enforced by deferred constraint triggers and per-plan serialization.
- Typed cross-module FK targets: `trhub.projects(id)`, `trhub.tasks(id)`, `trhub.training_programs(id)`, `trhub.documents(id)`; all UUID with `ON DELETE RESTRICT`.
- Human actor -> `user_accounts(id)`; evaluated Member/owner/assignee -> `members(id)`. History `actor_kind` is constrained to User/System/Service; User requires account FK, autonomous System/Service has NULL actor_user_id.
- Only verified/current measurements count in confirmed reporting; approval is distinct from publication.
- All status transitions are trusted-server-controlled and append-only audited; no hard deletion.

### 6.4 Lifecycle source
The independently approved lifecycle definitions for all EPM entities, including derived Overdue display states, are recorded in:
`docs/database/physical-design/EVALUATION-PERFORMANCE-v1.0-PHYSICAL-DESIGN-REGISTER.md`
The lifecycle decisions are approved; executable DDL and tests remain pending.

## 7. Modules 5–9 — recovered approved inventories

The user's subsequent project approval confirms groups 5–9 as approved. The recovered `TR_Hub_Master_Database_Design_v1.0_Review_Draft.docx` supplies detailed field/type proposals, while later approval history supplies the approval status. The complete source reconciliation, including unresolved physical decisions and dependencies, is recorded in `docs/database/physical-design/MODULES-5-9-SOURCE-RECONCILIATION-v1.0.md`.

### 7.1 Meetings & Approvals — 9 entities
`MEETINGS`, `MEETING_PARTICIPANTS`, `MEETING_AGENDAS`, `MEETING_MINUTES`, `MEETING_DECISIONS`, `APPROVAL_POLICIES`, `APPROVAL_REQUESTS`, `APPROVAL_STEPS`, `APPROVAL_DECISIONS`.

### 7.2 Documents Management — 8 entities
`DOCUMENT_CATEGORIES`, `DOCUMENTS`, `DOCUMENT_VERSIONS`, `DOCUMENT_LINKS`, `DOCUMENT_ACCESS_RULES`, `DOCUMENT_TAGS`, `DOCUMENT_TAG_LINKS`, `DOCUMENT_ACCESS_LOG`.

### 7.3 Communication & Notifications — 9 new entities
`ANNOUNCEMENTS`, `ANNOUNCEMENT_TARGETS`, `COMMUNICATION_CHANNELS`, `CHANNEL_MEMBERS`, `MESSAGES`, `MESSAGE_ATTACHMENTS`, `MESSAGE_READ_STATUS`, `NOTIFICATION_PREFERENCES`, `NOTIFICATION_DELIVERY_LOG`. The existing IAM `NOTIFICATIONS` table remains the only canonical notification record and is not duplicated.

### 7.4 Surveys Management — 11 entities
`SURVEYS`, `SURVEY_SECTIONS`, `SURVEY_QUESTIONS`, `SURVEY_QUESTION_OPTIONS`, `SURVEY_DISTRIBUTIONS`, `SURVEY_RECIPIENTS`, `SURVEY_RESPONSES`, `SURVEY_ANSWERS`, `SURVEY_ANSWER_OPTIONS`, `SURVEY_INVITATION_TOKENS`, `SURVEY_RESPONSE_LOG`.

### 7.5 Reports & Analytics — 7 entities
`REPORT_DEFINITIONS`, `REPORT_FILTERS`, `REPORT_SCHEDULES`, `REPORT_EXPORT_LOG`, `DASHBOARD_DEFINITIONS`, `DASHBOARD_WIDGETS`, `DASHBOARD_USER_PREFERENCES`.

### 7.6 Approval and implementation status
These are approved logical inventories. The recovered v1.0 artifact provides core field/type proposals, not a complete per-column physical approval. Exact nullability/defaults, actor/audit coverage, lifecycle edges, RLS and tests remain in the physical-design reconciliation. The explicit open decisions and safety rules are not silently treated as resolved. No module 5–9 DDL is authorized by this catalog. See `docs/database/physical-design/CROSS-MODULE-DEPENDENCY-GRAPH-v1.0.md` for source-derived cross-module FK dependencies and provisional migration batches.

## 8. Cross-module relationship contracts already approved
- EPM project references -> `trhub.projects(id)`.
- EPM task references -> `trhub.tasks(id)`.
- EPM program references -> `trhub.training_programs(id)`.
- EPM evidence document references -> `trhub.documents(id)`.
- FK existence never grants authorization. Source, target, committee scope, sensitivity, and action permissions are checked independently.
- Project membership, task assignment, training participation, document linkage, or survey participation do not confer access to linked EPM/private records.
- Each committee member has an internal account; external trainees remain records-only.
- The Super Admin account is separate from ordinary member accounts.

## 9. Reconciliation gaps and next actions
| Gap | Required action | Gate |
|---|---|---|
| Original detailed Master Database Design v1.0 source not in repo | Recover source artifact and reconcile each entity/field/relationship against this register | G1 |
| Training Management exact 18 entity names | Recover original approved inventory | G1 |
| Meetings & Approvals entity inventory | Recover original approved inventory | G1 |
| Documents Management entity inventory | Recover original approved inventory | G1 |
| Communication & Notifications entity inventory | Recover original approved inventory | G1 |
| Surveys Management entity inventory | Recover original approved inventory | G1 |
| Reports & Analytics entity inventory | Recover original approved inventory | G1 |
| Planning & Projects field-level dictionary | Reconcile against original detailed source | G1/G2 |
| IAM logical-to-physical field dictionary | Reconcile current live schema with approved source and migration provenance | G0/G1/G2 |
| Migration source files 0002–0010 | Recover exact SQL from trusted source; never reconstruct | G0 |

## 10. Safety and status
- This document is a traceability catalog, not an assertion that every original logical field definition has been recovered.
- No design decisions are reopened or changed here.
- No SQL migration was created.
- No Supabase live schema, RLS policy, grant, helper, Auth setting, user, or data was changed.
- EPM-001–EPM-262 and PP-001–PP-045 are documented acceptance criteria; they must not be represented as executed tests without actual test output.
- G1 remains **BLOCKED** until the original detailed approved inventories for all nine groups are restored and reconciled.
- G0 remains **BLOCKED** until exact migration source files 0002–0010 are recovered and verified.
