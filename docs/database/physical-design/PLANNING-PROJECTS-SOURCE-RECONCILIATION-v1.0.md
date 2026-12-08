# Planning & Projects v1.0 — Source Recovery & Reconciliation

**Date:** 2026-12-08  
**Status:** Source recovered; logical-to-physical reconciliation documented; physical dictionary completion still required  
**Target:** PostgreSQL 17.12, schema `trhub`

## 1. Recovered source artifacts

Two previously retained Library artifacts were recovered and read in full:

1. `TR_Hub_Unified_ERD_Data_Dictionary_v0.9.docx` — contains the original Planning & Projects entity/field summary and relationships.
2. `TR_Hub_Master_Database_Design_v1.0_Review_Draft.docx` — contains architecture conflict resolutions, including typed task-context links and separate task-vs-assignment status history. The document itself labels groups 5–9 as a review draft; subsequent user approvals recorded in project history supersede that draft status for those groups.

The v0.9 Planning & Projects section explicitly labels the group “v1.0 approved” and gives the following 16 logical entities. The later corrected inventory in the project repository remains the controlling logical inventory.

## 2. Controlling 16 logical entities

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
14. `TASK_CONTEXT_LINK` (logical relationship family; see physical resolution below)
15. `TASK_UPDATES`
16. `TASK_STATUS_HISTORY`

This is the corrected 16-entity logical inventory. Do not restore the earlier provisional 19-entity logical list as if it were the approved logical inventory.

## 3. Recovered source field summary (v0.9)

The following is a transcription/normalization of the source's core fields, not a complete PostgreSQL physical dictionary. Types, nullability, defaults, audit fields, exact status values, and all constraints must be finalized from approved decisions and implementation contracts; they must not be inferred from this summary.

| Logical entity | Recovered core fields / references | Source rule |
|---|---|---|
| PLANS | id; plan_type; parent_plan_id; title; year; period_no; status | Annual/Quarterly/Monthly hierarchy; one annual plan per year; validate hierarchy and period sequence |
| PLAN_OBJECTIVES | id; plan_id; parent_objective_id; title; description; status | Objective belongs to one plan; annual → quarterly → monthly objective hierarchy and temporal compatibility |
| OBJECTIVE_KPIS | id; objective_id; name; unit; target_value; calculation_method | KPI belongs to an objective |
| KPI_MEASUREMENTS | id; objective_kpi_id; measured_at; actual_value; source_ref; recorded_by | Measurements are historical; do not overwrite prior measurements |
| PROJECTS | id; name; description; status; start_date; end_date; project_manager_member_id | One central project record |
| PROJECT_PLAN_LINKS | id; project_id; plan_id | A project may link to multiple plans; prevent duplicate pairs |
| PROJECT_OBJECTIVES | id; project_id; objective_id | Many-to-many; unique project/objective pair |
| PROJECT_TEAM_MEMBERSHIPS | id; project_id; member_id; role; start_date; end_date | Dated team membership |
| PROJECT_MILESTONES | id; project_id; title; due_date; status; completed_at | Project milestones |
| PROJECT_UPDATES | id; project_id; update_text; progress_value; created_by; created_at | Chronological project updates |
| PROJECT_DELIVERABLES | id; project_id; title; status; document_id nullable | Uses central document library |
| TASKS | id; title; description; created_by; source_type; due_date; status | One central task record |
| TASK_ASSIGNMENTS | id; task_id; member_id; assignment_status; due_date; completed_at | Independent assignment per member |
| TASK_CONTEXT_LINK | id; task_id; context_type; context_id | Logical task-context relationship family; physical resolution is typed links, not an unconstrained polymorphic FK |
| TASK_UPDATES | id; task_assignment_id; update_text; created_by; created_at | Execution updates per assignment |
| TASK_STATUS_HISTORY | id; task_id; old_status; new_status; changed_by; changed_at | Preserve task-level status transitions |

## 4. Reconciled task-context and status-history architecture

The v1.0 review artifact explicitly resolves the earlier v0.9 polymorphic task context design:

- Do not implement a single `context_type + context_id` pair as a writable polymorphic reference.
- Implement the logical `TASK_CONTEXT_LINK` family through three physical typed link tables:
  - `TASK_PROJECT_LINKS` — `task_id` FK + `project_id` FK.
  - `TASK_MEETING_LINKS` — `task_id` FK + `meeting_id` FK.
  - `TASK_PROGRAM_LINKS` — `task_id` FK + `program_id` FK.
- Each physical link must use real FKs, explicit uniqueness, and independent authorization. A link never grants access to its target.
- Keep `TASK_STATUS_HISTORY` for task-level status transitions.
- Add `TASK_ASSIGNMENT_STATUS_HISTORY` for each member assignment's independent status transitions.

This reconciles the approved 16 logical entities with the previously recorded 19-table Planning & Projects RLS/physical implementation inventory: the logical task-context family expands into three physical tables (+2), and assignment status history is a separate physical table (+1). The logical inventory remains 16; the physical table inventory becomes 19. The three typed task link tables replace the one polymorphic implementation; they are not extra business concepts.

## 5. Recovered user-approved behavior and authorization

- Plan hierarchy is Annual → Quarterly → Monthly. Exactly one annual plan per year; at most four quarterly children; three monthly children per quarter. Child plans require a compatible parent.
- Objectives are hierarchical and must remain temporally compatible with their plan hierarchy.
- Projects may link to multiple plans and multiple objectives.
- A task is one central record. Member assignments are independent rows with their own status, due date, completion time, and execution history.
- Completing one member's assignment does not close the task for other assignees.
- Project/task analytics derive from assignment data rather than duplicated aggregate state.
- Preserve historical records; use archive/cancel/correction rather than hard deletion.
- All members may read published annual/quarterly/monthly plans and published child objectives only. They may not read drafts or internal KPI measurements and may not edit, publish, or approve plans unless separately authorized.
- Project team membership grants visibility only to the project's non-sensitive working context; it does not grant administrative authority or access to restricted EPM records.
- An assignee may view/update their own assignment, submit progress/execution updates and deliverables, record delays, and request an extension.
- An assignee may not reassign work, modify another member's assignment, change task deadlines, delete records, or finally close the task without a separate permission.
- Membership, assignment, and relationship rows are not authorization grants; server authorization and RLS independently enforce record scope and action permissions.

## 6. Physical dictionary completion still required

The recovered artifacts do not fully define the following for every physical table:

1. Exact PostgreSQL type, nullability, default, generated expression, and allowed text values for each field.
2. Exact actor/audit field names and whether each is mandatory.
3. All FK delete/update actions and committee-scope enforcement.
4. Complete lifecycle enumerations and permitted transition edges.
5. Unique, CHECK, exclusion, partial-index, and composite-index definitions.
6. Exact attributes on typed task link tables and assignment history.
7. Cross-module FK order and trusted write workflows.
8. Table-by-table RLS scope, safe projections, and positive/negative authorization tests.
9. PP-001–PP-045 criterion text mapped to executable tests; the criteria are not represented as executed tests.

No fields or constraints are to be invented to fill these gaps. The source v0.9 is a logical summary; the v1.0 conflict-resolution decisions and later explicit user approvals control where they are more specific.

## 7. Implementation decision

- Source recovery is complete for the logical 16-entity Planning & Projects inventory and the task-context architecture resolution.
- Physical implementation inventory is 19 tables, with the mapping above.
- This report does not authorize migration generation or live DDL.
- Next design work: produce the complete 19-table physical data dictionary, resolve each remaining field/constraint against the source and approved user decisions, then derive the dependency graph, RLS matrix, and executable tests.
