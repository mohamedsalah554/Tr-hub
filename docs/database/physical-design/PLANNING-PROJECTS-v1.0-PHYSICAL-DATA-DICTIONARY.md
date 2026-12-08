# Planning & Projects — Physical Data Dictionary v1.0 (Source-Reconciled)

**Prepared:** 2026-12-08  
**Target:** PostgreSQL 17.12 / `trhub`  
**Status:** Source-reconciled working dictionary; NOT executable DDL and NOT authorization to migrate.  
**Logical inventory:** 16 approved entities.  
**Physical inventory:** 19 tables after typed-link and assignment-history reconciliation.

## 1. Source hierarchy and interpretation

The approved v0.9 unified ERD/data dictionary supplies the 16 logical entity names and core fields. The v1.0 conflict-resolution source establishes the physical representation:
- `TASK_CONTEXT_LINK` is a logical family, not a writable polymorphic table.
- Replace it with `TASK_PROJECT_LINKS`, `TASK_MEETING_LINKS`, and `TASK_PROGRAM_LINKS`, each with a real FK.
- Retain `TASK_STATUS_HISTORY` for central task state changes.
- Add `TASK_ASSIGNMENT_STATUS_HISTORY` for each member's independent assignment state changes.

Thus 16 logical concepts map to 19 physical tables (+2 for three typed context links replacing one logical family, +1 assignment-level history). This does not change the approved logical entity count.

## 2. Approved logical inventory and field dictionary

Conventions:
- UUID PK with `gen_random_uuid()` is the approved general PostgreSQL convention.
- Field lists below are the source-confirmed logical/core fields. Type/nullability/default are included only when supported by the recovered source or global convention.
- Unspecified physical details are explicitly unresolved; do not infer them from names.
- FK relationships use RESTRICT for historical business data unless a specific dependent-child exception is reviewed.

| Logical entity | Source-confirmed core fields | Physical mapping / notes |
|---|---|---|
| PLANS | id; plan_type; parent_plan_id; title; year; period_no; status | `plans`; parent_plan_id nullable self-FK. plan_type values Annual/Quarterly/Monthly. |
| PLAN_OBJECTIVES | id; plan_id; parent_objective_id; title; description; status | `plan_objectives`; plan_id FK; parent_objective_id nullable self-FK. |
| OBJECTIVE_KPIS | id; objective_id; name; unit; target_value; calculation_method | `objective_kpis`; objective_id FK. target_value nullable in source summary. |
| KPI_MEASUREMENTS | id; objective_kpi_id; measured_at; actual_value; source_ref; recorded_by | `kpi_measurements`; objective_kpi_id FK; recorded_by actor maps to user_accounts only after actor-column convention confirmation. Historical measurements are not overwritten. |
| PROJECTS | id; name; description; status; start_date; end_date; project_manager_member_id | `projects`; project_manager_member_id -> members. |
| PROJECT_PLAN_LINKS | id; project_id; plan_id | `project_plan_links`; both FKs; unique project/plan pair required by link semantics. |
| PROJECT_OBJECTIVES | id; project_id; objective_id | `project_objectives`; project/objective FKs; unique pair required. |
| PROJECT_TEAM_MEMBERSHIPS | id; project_id; member_id; role; start_date; end_date | `project_team_memberships`; project/member FKs; temporal membership and non-overlap semantics need physical constraints. |
| PROJECT_MILESTONES | id; project_id; title; due_date; status; completed_at | `project_milestones`; project FK. |
| PROJECT_UPDATES | id; project_id; update_text; progress_value; created_by; created_at | `project_updates`; project FK; created_by actor -> user_accounts; progress_value is a percentage-like value only if approved source confirms range 0..100. |
| PROJECT_DELIVERABLES | id; project_id; title; status; document_id nullable | `project_deliverables`; project FK; document_id nullable FK -> documents. File bytes stay in object storage. |
| TASKS | id; title; description; created_by; source_type; due_date; status | `tasks`; central task record. source_type is source-confirmed but its allowed values/meaning need exact resolution; typed links are separate. |
| TASK_ASSIGNMENTS | id; task_id; member_id; assignment_status; due_date; completed_at | `task_assignments`; task/member FKs; one independent assignment per member per task unless an explicit re-assignment history design is approved. |
| TASK_CONTEXT_LINK | id; task_id; context_type; context_id | Logical concept only. Not implemented physically; replaced by three typed tables below. |
| TASK_UPDATES | id; task_assignment_id; update_text; created_by; created_at | `task_updates`; task_assignment FK; created_by actor -> user_accounts. Updates are tied to an individual assignment. |
| TASK_STATUS_HISTORY | id; task_id; old_status; new_status; changed_by; changed_at | `task_status_history`; task FK; changed_by actor -> user_accounts. Append-only transition record. |

## 3. Reconciled physical-only tables (19 total)

| Physical table | Required fields confirmed by v1.0 conflict resolution | Constraints / open details |
|---|---|---|
| TASK_PROJECT_LINKS | id UUID PK; task_id UUID FK -> tasks; project_id UUID FK -> projects | Unique(task_id, project_id); both real FKs; immutable context history behavior to be confirmed. |
| TASK_MEETING_LINKS | id UUID PK; task_id UUID FK -> tasks; meeting_id UUID FK -> meetings | Unique(task_id, meeting_id); dependency on Meetings & Approvals. |
| TASK_PROGRAM_LINKS | id UUID PK; task_id UUID FK -> tasks; program_id UUID FK -> training_programs | Unique(task_id, program_id); dependency on Training Management. |
| TASK_ASSIGNMENT_STATUS_HISTORY | id UUID PK; task_assignment_id UUID FK -> task_assignments; old_status; new_status; changed_by; changed_at | Append-only per-assignment transition history. Exact status vocabulary follows assignment state machine; preserve reason/actor/time if confirmed in approved workflow register. |

The 19 physical tables are the 15 direct logical tables excluding TASK_CONTEXT_LINK + 3 typed links + assignment status history. TASK_STATUS_HISTORY remains one of the 15.

## 4. Approved behavioral and authorization invariants

### 4.1 Plans and objectives
- Plan hierarchy: Annual -> Quarterly -> Monthly.
- Exactly one Annual plan per year; at most four Quarterly plans per year; three Monthly plans per quarter.
- Child plans require a compatible parent and period.
- Objectives are hierarchical and period-compatible.
- Members may read published annual/quarterly/monthly plans and their child objectives only.
- Members cannot read drafts/internal KPI measurements or edit, publish, or approve plans/objectives.

### 4.2 Projects
- A project may link to multiple plans and multiple objectives.
- Project team membership supports working-context access only: project objectives, milestones/dates, progress updates, and deliverables, subject to linked-document permission.
- Project membership does not grant access to other members' assignments/updates, sensitive EPM evaluations, restricted documents, or unrelated projects.
- Membership is not an authorization grant by itself; server authorization and RLS must independently validate scope and action.

### 4.3 Tasks and assignments
- One central task can have multiple independent member assignments.
- Each assignment has its own status, due date, completion timestamp, and execution history.
- One assignee completing their assignment does not close the central task for other assignees.
- An assignee may view the task/project context and update only their own assignment, submit execution/progress updates and deliverables, record a delay reason, and request an extension.
- An assignee cannot reassign, edit another member's assignment, change the central deadline, delete records, or finally close the central task without separate permission/approval.
- Project/task analytics are derived from assignment-level data where relevant; do not infer completion from a single assignment.
- No hard deletion of historical tasks, assignments, updates, or status history. Archive/cancel/correct workflows preserve history.

## 5. Cross-module dependency graph

| P&P table | Parent dependencies |
|---|---|
| PLANS | self-reference (parent_plan_id) |
| PLAN_OBJECTIVES | PLANS; self-reference (parent_objective_id) |
| OBJECTIVE_KPIS | PLAN_OBJECTIVES |
| KPI_MEASUREMENTS | OBJECTIVE_KPIS; USER_ACCOUNTS actor |
| PROJECTS | MEMBERS (project_manager_member_id) |
| PROJECT_PLAN_LINKS | PROJECTS, PLANS |
| PROJECT_OBJECTIVES | PROJECTS, PLAN_OBJECTIVES |
| PROJECT_TEAM_MEMBERSHIPS | PROJECTS, MEMBERS |
| PROJECT_MILESTONES | PROJECTS |
| PROJECT_UPDATES | PROJECTS, USER_ACCOUNTS actor |
| PROJECT_DELIVERABLES | PROJECTS, DOCUMENTS (nullable) |
| TASKS | USER_ACCOUNTS actor; optional typed context represented only in link tables |
| TASK_ASSIGNMENTS | TASKS, MEMBERS |
| TASK_PROJECT_LINKS | TASKS, PROJECTS |
| TASK_MEETING_LINKS | TASKS, MEETINGS |
| TASK_PROGRAM_LINKS | TASKS, TRAINING_PROGRAMS |
| TASK_UPDATES | TASK_ASSIGNMENTS, USER_ACCOUNTS actor |
| TASK_STATUS_HISTORY | TASKS, USER_ACCOUNTS actor |
| TASK_ASSIGNMENT_STATUS_HISTORY | TASK_ASSIGNMENTS, USER_ACCOUNTS actor |

## 6. Constraints/indexes to implement after exact field mapping

- Unique annual plan per year.
- Quarterly count/period validity and monthly parent/period compatibility require transactional validation; a simple row CHECK cannot validate cross-row counts.
- Unique project/plan, project/objective, task/project, task/meeting, task/program pairs.
- Objective and plan hierarchy must prevent cycles and enforce compatible periods.
- Project team membership periods must be valid; overlap policy needs a confirmed rule before an exclusion constraint.
- Task assignment uniqueness and re-assignment semantics must be confirmed.
- Task/assignment history tables are append-only from client perspective.
- Every FK receives an index unless a demonstrably equivalent leading-column index exists.
- Status/date composite and partial active indexes follow actual dashboard query patterns; validate with EXPLAIN ANALYZE.
- Historical FK deletion defaults to RESTRICT; no cascade that erases operational history.

## 7. Physical details still unresolved (do not guess)

1. Exact nullability and defaults for every field, including audit/actor fields.
2. Exact plan_type, plan status, objective status, KPI calculation_method, task source_type, task status, assignment_status, milestone/deliverable status vocabularies and transition edges.
3. Whether plan period_no is NULL for Annual, 1..4 for Quarterly, and 1..3 for Monthly (the hierarchy/count rule is approved; exact column encoding still needs a final physical rule).
4. Whether plan uniqueness includes archived plans and how a year is reopened.
5. Exact plan/objective compatibility constraints and handling of revised published plans.
6. KPI unit type/reference and whether target_value/actual_value use NUMERIC(18,6); source values need type confirmation.
7. Whether multiple measurements per KPI/period are permitted, and correction/supersession semantics.
8. Project role vocabulary and membership overlap/renewal semantics.
9. Project progress range, calculation method, and whether progress_value is stored or derived.
10. Whether task assignment due_date may differ from the central task due_date and the authority to approve extension requests.
11. Task assignment uniqueness, removal/reassignment, and whether a second historical assignment row may be created for the same task/member.
12. Exact old/new status columns and reason fields for both history tables.
13. Typed link lifecycle: whether removing a task-context link is allowed and how history is retained.
14. Exact document delivery relation and whether deliverable title/status changes require a new document version.
15. Exact created/updated/archive audit field coverage and bootstrap actor handling.

## 8. Acceptance and test traceability

PP-001–PP-045 are prior acceptance criteria, not executed database tests. Project context only confirms tests had been progressed through PP-018; the exact PP-019–PP-045 statements were not recovered in the current source set. Do not recreate their wording from memory. Rebuild executable test cases from the approved invariants above and recover the exact original acceptance text if it is needed for traceability.

Required automated test families:
- plan hierarchy, period compatibility, annual/quarterly/monthly cardinality and concurrency;
- objective hierarchy/cycle prevention;
- multi-plan/multi-objective project links and duplicate rejection;
- team membership scope and document-permission inheritance boundaries;
- task multi-context typed FK integrity;
- independent assignment completion and task aggregate behavior;
- assignee own-row update versus other-assignee denial;
- deadline/reassignment/final-close denial;
- append-only task and assignment history;
- archive/cancel/correction and FK RESTRICT preservation;
- RLS positive/negative tests across Super Admin, System Admin, Deputy Admin, and Member.

## 9. Readiness

**P&P is NOT READY for DDL.** Logical inventory, core fields, physical 19-table mapping, and approved behavior are reconciled. The unresolved list in section 7 must be closed, then the dependency graph, trusted workflows, RLS matrix, and isolated executable tests must be completed. Do not generate or apply production migrations from this dictionary alone.

No live Supabase schema, policy, grant, Auth setting, user, or data was changed while preparing this document.
