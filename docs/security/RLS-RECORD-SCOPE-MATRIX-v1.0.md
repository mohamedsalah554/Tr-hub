# Planning & Projects — RLS Record-Scope Matrix v1.0

Status: Approved decisions captured; detailed table-by-table policy mapping remains in progress.
Scope: Qalyubia Training & Development Committee only. Server-side authorization is authoritative. Deny by default.

## Role baseline
- **Super Admin:** sole global administrator; full authority including IAM/security/audit/export.
- **System Admin:** technical administration only through explicit granular delegation from Super Admin; no blanket authority.
- **Deputy Admin:** broad operational authority across modules 2–9 within committee scope, subject to sensitive-data and workflow gates; no IAM/security/audit/export authority.
- **Member:** own/assigned/participating/shared scope only, except the approved committee-wide read visibility for published plans and objectives.

## Approved Planning & Projects decisions

### 1. Plans and objectives
- Every authenticated committee Member can read published annual, quarterly, and monthly plans and their published objectives committee-wide.
- Draft, in-review, archived, and otherwise unpublished plans/objectives are not visible to Members under this rule.
- Member access is read-only: no create, update, publish, approve, archive, or delete.
- Internal KPI measurements and measurement history are excluded from this member-wide visibility rule.
- Reading a published plan/objective does not grant access to linked project/task records.

### 2. Project team membership
- An active project team Member can read the full non-sensitive project workspace: project details, linked objectives, milestones, progress updates, and deliverables where the linked document's own confidentiality/access rules permit.
- Team membership alone grants no project administration or blanket mutation rights.
- It does not grant access to other members' task assignments/private updates, sensitive evaluations, restricted documents, or unrelated committee records.
- Membership access is time-bounded by start date, end date, and revocation.
- Project membership and published-plan visibility are independent scopes.

### 3. Task assignees
- An assigned Member can read task details and permitted linked project context.
- The assignee can update only their own assignment status through allowed transitions, add execution/progress updates, submit deliverables, and record delay reasons or extension requests.
- Without separate explicit permission/workflow, the assignee cannot reassign the task, edit another member's assignment, change the authoritative due date, delete the task, or finally close/approve the task.
- Updates and assignment changes must be attributed to the authenticated actor and retained in history.
- Project team membership alone does not expose private assignment updates.

## Table inventory from approved logical design
Expected entities to map individually:
- PLANS
- PLAN_OBJECTIVES
- OBJECTIVE_KPIS
- KPI_MEASUREMENTS
- PROJECTS
- PROJECT_PLAN_LINKS
- PROJECT_OBJECTIVES
- PROJECT_TEAM_MEMBERSHIPS
- PROJECT_MILESTONES
- PROJECT_UPDATES
- PROJECT_DELIVERABLES
- TASKS
- TASK_ASSIGNMENTS
- TASK_UPDATES
- TASK_STATUS_HISTORY
- Typed task-context link tables as defined by Master Database Design v1.0. Do not implement the old polymorphic TASK_CONTEXT_LINK(context_type, context_id) design from the earlier v0.9 dictionary.

## Mandatory policy dimensions
For each physical table, define:
1. SELECT scope by role and record relationship.
2. INSERT authority and trusted actor attribution.
3. UPDATE scope, editable fields, and workflow transitions.
4. DELETE policy (default deny; archive/soft-delete preferred).
5. Sensitive-field and document-confidentiality gates.
6. Membership/assignment start, end, and revocation handling.
7. Required audit/history events.
8. Cross-table access implications; a parent record's visibility must not accidentally grant child-record visibility.

## Security implementation gates
- Resolve identity from auth.uid() to exactly one active trhub.user_accounts.auth_subject; derive member_id server-side.
- Enforce lifecycle, permission, record scope, field scope, workflow, and session freshness server-side.
- Protected operations use the trusted server-side gateway. Direct client Data API remains disabled unless equivalent enforcement is demonstrated.
- Session revocation propagation ceiling: 60 seconds; invalidate sooner where possible.
- No live RLS policies, grants, helpers, or module schema are authorized by this documentation alone.
