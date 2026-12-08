# TR Hub — Cross-Module Dependency Graph v1.0

**Prepared:** 2026-12-08  
**Target:** PostgreSQL 17.12 / `trhub`  
**Status:** Source-derived dependency register; provisional until every physical dictionary is closed. Not migration authorization.

## 1. Module inventory baseline

| Module | Approved logical entities / baseline |
|---|---:|
| IAM | 13 existing live tables |
| Planning & Projects | 16 logical entities -> 19 physical tables |
| Training Management | 18 |
| EPM | 16 core entities + approved support tables |
| Meetings & Approvals | 9 |
| Documents Management | 8 |
| Communication & Notifications | 9 new tables; reuse IAM NOTIFICATIONS |
| Surveys Management | 11 |
| Reports & Analytics | 7 |

## 2. Authoritative FK dependency edges

### IAM
- All modules depend on `members` for business-member identity and/or `user_accounts` for human actor identity.
- Role/policy references use `system_roles` and permission vocabulary from IAM.
- Never confuse `members.id` (business person) with `user_accounts.id` (authenticated actor).

### Planning & Projects
- `plans.parent_plan_id` -> `plans.id`.
- `plan_objectives.plan_id` -> `plans.id`; `parent_objective_id` -> `plan_objectives.id`.
- `objective_kpis.objective_id` -> `plan_objectives.id`.
- `kpi_measurements.objective_kpi_id` -> `objective_kpis.id`; `recorded_by` -> `user_accounts.id`.
- `projects.project_manager_member_id` -> `members.id`.
- `project_plan_links` -> `projects`, `plans`; `project_objectives` -> `projects`, `plan_objectives`.
- `project_team_memberships` -> `projects`, `members`; milestones/updates/deliverables -> `projects`.
- `project_updates.created_by` -> `user_accounts.id`; `project_deliverables.document_id` -> `documents.id` (nullable).
- `tasks.created_by` -> `user_accounts.id`; assignments -> `tasks`, `members`; task updates -> assignments + actor; task histories -> task/assignment + actor.
- Typed task context: `task_project_links` -> tasks/projects; `task_meeting_links` -> tasks/meetings; `task_program_links` -> tasks/training_programs.

### Training Management
- Programs parent sessions, enrollments, and program trainers.
- Trainers link optionally to members; trainer specialties/qualifications/experiences/certifications depend on trainers.
- Trainer qualifications/certifications may reference `documents.id`.
- Sessions depend on training programs; session trainers depend on sessions/trainers.
- Trainees may optionally link to members; enrollments depend on trainees/programs; attendance depends on trainees/sessions and must validate enrollment in the same program.
- Trainee import rows depend on import batches and preserve row-level validation outcome.
- Trainee performance evaluations depend on trainee/program/session and criteria/scores according to the approved Training dictionary.

### Documents Management
- Categories self-reference.
- Documents depend on categories, user_accounts, and document_versions (current_version_id nullable).
- Document versions depend on documents and user_accounts.
- Document links depend on documents and typed target parents: projects, programs, sessions, meetings, tasks, members, surveys.
- Access rules depend on documents and exactly one of user_accounts/system_roles/organizational_positions.
- Tag links depend on documents/tags; access log depends on documents/users.
- Storage objects live outside PostgreSQL; the database stores private storage key/checksum metadata only.

### Meetings & Approvals
- Participants/agenda/minutes/decisions depend on meetings.
- Participants/organizers/agenda presenters/decision owners use members; actor/preparer/reviewer/decision maker use user_accounts.
- Minutes may reference documents; decisions may reference central tasks.
- Approval requests depend on policies and requester; typed targets reference projects/programs/meetings/documents/surveys.
- Approval steps depend on requests and exactly one approver user or role; decisions depend on steps and user_accounts.

### Communication & Notifications
- Announcements depend on user_accounts; targets depend on announcements and one of members/roles/positions.
- Channels depend on user_accounts; channel members depend on channels/members.
- Messages depend on channels, sender user, and optional parent message; attachments depend on messages/documents; read status depends on messages/users.
- Notification preferences depend on users; delivery log depends on the existing IAM `notifications` table. Do not create a second notification source.

### Surveys Management
- Sections -> surveys; questions -> sections; options -> questions.
- Distributions -> surveys and distributing user.
- Recipients -> distributions and optionally member/trainee identity under the public-vs-targeted recipient rule.
- Responses -> surveys and optionally recipients; anonymous response design must prevent identity linkage.
- Answers -> responses/questions and optional documents; answer options -> answers/question options.
- Invitation tokens -> recipients; response log -> responses and optional actor.

### EPM
- Member evaluations depend on IAM members/users and EPM periods/criteria.
- Committee KPI measurements depend on indicators, periods, and actor users.
- Project evaluations -> projects; program evaluations -> training_programs.
- Impact plans -> members and typed project/program link tables; indicators -> plans/measurement units; baseline/actual measurements -> indicators and optional documents; follow-ups -> plans/members.
- Recommendations depend on exactly one typed eligible EPM source, assigned member, and optional central task.
- History/version/correction structures depend on EPM subject tables, user_accounts, and version-chain references.

### Reports & Analytics
- Report filters/schedules/export logs depend on report definitions and user_accounts.
- Dashboard widgets depend on dashboard definitions; user preferences depend on dashboards/users.
- Data sources must be approved safe views/projections from source modules; reports never become operational source-of-truth tables.

## 3. Dependency order and circular references

The graph contains intentional reference cycles that must be handled explicitly:
1. `documents.current_version_id` -> `document_versions.document_id` -> `documents.id`. Create tables first with nullable current_version_id, then add/validate FK and same-document trigger/transaction rule.
2. `meeting_minutes` -> `documents`, while `document_links` may reference `meetings`. Create parent tables before adding cross-links; defer selected FK additions until both modules exist.
3. `project_deliverables` -> `documents`; `document_links` -> projects/tasks/meetings/programs/surveys. Build the documents core before dependent link tables or add the typed FK constraints in a later migration.
4. `approval_requests` references projects/programs/meetings/documents/surveys. Create it only after all target tables exist, or stage typed FKs in a follow-up migration.
5. `task_meeting_links` references meetings and `meeting_decisions` references tasks. Create both module cores, then add the cross-module constraints.
6. EPM depends on Projects, Training, and Documents; those parent dictionaries and DDL must precede EPM FKs.

No cycle is solved by dropping referential integrity or using unconstrained polymorphic `entity_type + entity_id`.

## 4. Provisional migration batches

| Batch | Contents | Exit condition |
|---|---|---|
| 0 | Migration provenance and IAM baseline | Exact 0002–0011 chain verified and clean replay |
| 1 | P&P core (plans/objectives/projects/tasks) | P&P field dictionary closed; plan/task/assignment invariants tested |
| 2 | Training core | 18-table dictionary closed; enrollment/attendance/import invariants tested |
| 3 | Documents core | Categories/documents/versions/tags/access rules closed; storage workflow tested |
| 4 | P&P/Training/Meetings/Document cross-links | All typed FKs and cycle-handling triggers tested |
| 5 | Meetings & Approvals | Approval routing and meeting decision workflows tested |
| 6 | Communication & Notifications | Notification reuse, delivery idempotency, channel scope tested |
| 7 | Surveys | Anonymous/public isolation, recipient/token/answer validation tested |
| 8 | EPM | Parent FKs available; EPM lifecycle/history/version tests pass |
| 9 | Reports & Analytics | Only safe projections; permission/export restrictions tested |
| 10 | RLS, trusted helpers, grants, seed integration | Positive and negative tests for every role/action/scope |
| 11 | Deployment candidate | Full replay, CI, security review, migration diff, recovery plan, separate approval |

This order is provisional. A generated graph from the final physical dictionaries must determine the final topological ordering and identify deferred constraints.

## 5. Security invariants across all edges

- FK existence, membership, assignment, enrollment, attendance, document linkage, or survey participation never grants access by itself.
- Resolve actor from verified session to active user_accounts; derive business member linkage server-side.
- Authorize source and target independently, including committee scope, record scope, field sensitivity, workflow state, and action.
- Use RESTRICT for historical business records by default; archive/revoke/correct instead of hard-delete.
- RLS remains deny-by-default until trusted helpers, safe projections, and executable tests are ready.
- Public access is limited to isolated published-public-survey intake and explicitly safe fields.
- Export remains restricted per the approved role decision; do not infer permission from dashboard/report visibility.

## 6. Readiness status

The source-derived graph is sufficiently complete to guide remaining dictionary work, but it is not yet a migration-ready graph because Training Management's full physical dictionary, IAM source reconciliation, and per-table FK nullability/delete rules remain incomplete. Gate G0 migration provenance is still blocked. No migration 0012 or live schema/security change is authorized.
