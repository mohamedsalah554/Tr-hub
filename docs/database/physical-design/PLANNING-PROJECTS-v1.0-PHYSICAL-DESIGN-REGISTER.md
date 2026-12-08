# Planning & Projects — Physical Design Register v1.0

**Status:** Physical-design inventory scaffold; NOT approved for DDL.  
**Logical baseline:** Approved Planning & Projects inventory (16 entities).  
**Target:** PostgreSQL 17.12, schema `trhub`.  
**Purpose:** Preserve approved entity names and confirmed relationships while identifying the missing field-level source. No column names beyond verified cross-module contract names are invented here.

## 0. Source recovery checkpoint — 2026-12-08
The original Library artifacts `TR_Hub_Unified_ERD_Data_Dictionary_v0.9.docx` and `TR_Hub_Master_Database_Design_v1.0_Review_Draft.docx` have been recovered. The v0.9 source contains core field summaries for the approved 16 logical entities; the v1.0 conflict-resolution section resolves task context into three typed physical link tables and separates task-level from assignment-level status history. The logical inventory remains 16; the reconciled physical inventory is 19 tables. See `docs/database/physical-design/PLANNING-PROJECTS-SOURCE-RECONCILIATION-v1.0.md` for the traceable source-to-physical mapping and remaining gaps.

The recovered source is a logical/core-field summary, not a complete per-column PostgreSQL dictionary. No migration is authorized by this checkpoint.

## 1. Approved entity inventory

| # | Logical entity | Physical table candidate | Field dictionary | DDL readiness |
|---:|---|---|---|---|
| 1 | PLANS | `trhub.plans` | Original fields/constraints missing | Blocked |
| 2 | PLAN_OBJECTIVES | `trhub.plan_objectives` | Original fields/constraints missing | Blocked |
| 3 | OBJECTIVE_KPIS | `trhub.objective_kpis` | Original fields/constraints missing | Blocked |
| 4 | KPI_MEASUREMENTS | `trhub.kpi_measurements` | Original fields/constraints missing | Blocked |
| 5 | PROJECTS | `trhub.projects` | Original fields/constraints missing | Blocked |
| 6 | PROJECT_PLAN_LINKS | `trhub.project_plan_links` | Original fields/constraints missing | Blocked |
| 7 | PROJECT_OBJECTIVES | `trhub.project_objectives` | Original fields/constraints missing | Blocked |
| 8 | PROJECT_TEAM_MEMBERSHIPS | `trhub.project_team_memberships` | Original fields/constraints missing | Blocked |
| 9 | PROJECT_MILESTONES | `trhub.project_milestones` | Original fields/constraints missing | Blocked |
| 10 | PROJECT_UPDATES | `trhub.project_updates` | Original fields/constraints missing | Blocked |
| 11 | PROJECT_DELIVERABLES | `trhub.project_deliverables` | Original fields/constraints missing | Blocked |
| 12 | TASKS | `trhub.tasks` | Original fields/constraints missing | Blocked |
| 13 | TASK_ASSIGNMENTS | `trhub.task_assignments` | Original fields/constraints missing | Blocked |
| 14 | TASK_CONTEXT_LINK | `trhub.task_context_link` | Original fields/constraints missing | Blocked |
| 15 | TASK_UPDATES | `trhub.task_updates` | Original fields/constraints missing | Blocked |
| 16 | TASK_STATUS_HISTORY | `trhub.task_status_history` | Original fields/constraints missing | Blocked |

Table names above are normalized physical-name candidates based on the approved logical entity names; they must be cross-checked against the original approved logical/physical naming convention before migration creation.

## 2. Confirmed logical constraints to preserve
- Plans support Annual, Quarterly, and Monthly levels in a hierarchy.
- Projects can link to multiple plans and multiple objectives.
- Projects support multiple team memberships.
- Task assignment is distinct from task context; do not collapse assignment into context.
- Task context may refer to project/meeting/program contexts as allowed by the approved design. Exact context representation must be recovered from the approved source.
- Membership, assignment, participation, or a relationship row is not itself an authorization grant. RLS and server authorization must independently enforce record scope and exact permission.
- Preserve history; do not introduce hard-delete behavior.

## 3. Confirmed cross-module contracts
The following physical target mappings were explicitly approved for EPM references:
- `trhub.projects(id)` — referenced by `PROJECT_EVALUATIONS.project_id` and `IMPACT_PLAN_PROJECT_LINKS.project_id`.
- `trhub.tasks(id)` — referenced by `PERFORMANCE_RECOMMENDATIONS.linked_task_id`.

The target primary keys are UUID. EPM references use `ON DELETE RESTRICT`. The parent table definitions and migrations do not yet exist in the inspected live schema/repository. The mapping is a design contract, not proof that these tables have been deployed.

## 4. Confirmed scope and authorization boundaries
- Deputy Admin: broad operational permissions for modules 2–9 within committee scope, but not global/system authority.
- Member: only own, assigned, participating, or explicitly shared records, plus specifically approved read-only access to published plans/objectives where the authorization matrix permits.
- Project team membership and task assignment do not confer access to restricted EPM evaluations or recommendations.
- Super Admin is global authority; System Admin receives only exact delegated technical permissions.
- Publish, approve, archive, and export are separate actions; no permission implies another.

## 5. Required recovery before physical dictionary completion
The original detailed Planning & Projects logical design must be restored and reconciled to supply:
1. Exact field names and business meaning for all 16 entities.
2. PK/FK columns, cardinality, optionality, and delete/update behavior.
3. Plan hierarchy rules and allowed plan levels.
4. Project-plan and project-objective relationship attributes and uniqueness rules.
5. Project team membership roles, date ranges, and lifecycle.
6. Task assignment and task-context semantics, including allowed context types.
7. Lifecycle states and transition rules for plans, projects, milestones, deliverables, and tasks.
8. Audit/history requirements and actor references.
9. Sensitive fields and safe member projections.
10. Index/query patterns and uniqueness/exclusion constraints.
11. Committee scoping and cross-module dependency order.
12. Acceptance criteria PP-001–PP-045 mapped to executable database/application tests.

## 6. Physical implementation blockers
- G1: original detailed field/relationship source is missing from the current repository.
- G2: exact physical field dictionary, nullability, defaults, constraints, indexes, and naming convention cannot be finalized without G1 source.
- G3: final dependency graph must include Training, Meetings, Documents, and any shared parent dependencies.
- G6/G7: table-level RLS matrix, safe projections, and executable positive/negative tests must be complete before grants/policies.
- G0: migration source SQL 0002–0010 must be recovered before any new migration is created.

## 7. Safety boundary
- This file is an inventory and gap register only.
- It does not invent or approve field names, status values, indexes, or DDL.
- No migration was created or applied.
- No Supabase live schema, policy, grant, helper, Auth setting, user, or data was changed.


## Recovered approved logical decisions — 2026-12-08
The following decisions were recovered from the user's prior approval conversation and are binding for subsequent physical design. They supplement the 16-entity inventory above; they do not authorize guessing missing field dictionaries.

### Planning hierarchy and project/task behavior
- Plans are hierarchical: Annual -> Quarterly -> Monthly.
- Exactly one annual plan per year; an annual plan may have at most four quarterly plans; each quarter has three monthly plans.
- A child plan requires its parent, and period compatibility must be enforced.
- Objectives are hierarchical.
- Projects may link to multiple plans and multiple objectives without duplicating project records.
- A task is one central record. Member assignments are separate rows with independent assignment status, dates, and execution history; one member completing their assignment does not close the task for other assignees.
- Analytics are derived from assignment data rather than stored as duplicated aggregate state.
- Historical records are retained; use archive/cancel/correction workflows rather than hard deletion. Audit significant operations and status transitions.

### Approved access boundaries
- Committee members may read published plans/objectives only; drafts, internal KPI measurements, and editing remain restricted.
- Project team membership grants visibility to the project's non-sensitive working context, not administrative authority and not access to restricted EPM records.
- An assignee may view/update their own assignment and submit execution updates, deliverables, delay reasons, and extension requests.
- An assignee may not reassign work, modify another member's assignment, change task deadlines, delete records, or finally close the task unless a separate permission authorizes that action.
- Membership, assignment, and relationship rows are not authorization grants by themselves; server authorization and RLS must independently enforce exact scope.

### Acceptance and readiness status
- Planning & Projects acceptance criteria PP-001–PP-045 are documented; PP-001–PP-018 had been accepted before work continued from PP-018, and PP-019–PP-045 expanded the role/action, sensitive-field, relationship-leakage, audit, and lifecycle coverage.
- These criteria are design/test specifications, not evidence of executed database tests.
- The restored conversation context confirms the business rules above, but does not supply the complete exact field-level dictionary, nullability/defaults, every FK action, lifecycle enumeration, or index/uniqueness specification for all entities.
- Therefore this recovery improves logical traceability but does not close the physical DDL blocker. No migration is authorized or generated from inferred fields.

