# Planning & Projects — RLS Record-Scope Matrix v1.0

**Status:** Table-by-table design increment recorded; policy SQL is not implemented.  
**Scope:** Qalyubia Training & Development Committee only. Deny by default. Server-side authorization is authoritative.  
**Source baseline:** Approved Master Database Design v1.0 decisions, the approved logical entities, and the approved Planning decisions recorded in the handoff. The earlier polymorphic `TASK_CONTEXT_LINK(context_type, context_id)` is explicitly superseded by typed task-link tables.

## 1. Role baseline and global enforcement

| Actor | Baseline |
|---|---|
| Super Admin | Sole global authority. Full application scope, including IAM/security/audit/export. |
| System Admin | No blanket module access. Exact technical/admin operations only when explicitly delegated by Super Admin; no audit, export, session revocation, protected IAM escalation, or Super Admin lifecycle. |
| Deputy Admin | Broad operational authority across modules 2–9 inside committee scope: normal create/view/update/publish/approve/archive. Still subject to field sensitivity, document confidentiality, record relationships, and workflow. No IAM/security/audit/export authority. |
| Member | Own/assigned/participating/shared scope, plus the approved committee-wide read-only exception for published plans and objectives. |
| Public visitor | No Planning & Projects access. |

Every decision must pass identity resolution, account lifecycle, exact permission, role/delegation ceiling, committee boundary, record relationship, field allowlist, workflow, and audit checks. A UI-hidden control is not a security boundary.

### Action notation

- **SA:** Super Admin.
- **DA:** Deputy Admin with the corresponding module action permission, committee scope, and valid workflow.
- **SY:** System Admin only with exact explicit delegation; otherwise deny.
- **M-PUB:** Member may read only a published plan/objective under the approved exception.
- **M-TEAM:** Member may read a non-sensitive project workspace record while active project-team membership is valid.
- **M-ASSIGNEE:** Member may access only the task/assignment scope granted to their own active assignment.
- **—:** Deny.
- DELETE is denied for all ordinary roles. Use archive/status transitions; historical records are retained.

## 2. Approved cross-record rules (must not be weakened)

1. **Published plans/objectives:** every authenticated committee Member can SELECT published annual, quarterly, and monthly plans and their published objectives. This is read-only. Draft, in-review, archived, and otherwise unpublished rows are denied. KPI values/history are not included. This rule does not expose linked projects or tasks.
2. **Project team:** active membership grants SELECT of the full non-sensitive project workspace (project profile, linked objectives, milestones, project progress updates, and deliverable metadata/content only when the linked document policy permits). Membership alone grants no INSERT/UPDATE/DELETE or project administration.
3. **Task assignee:** the assigned Member can SELECT task details and permitted linked project context; update only their own assignment status through allowed transitions; add execution updates; submit task deliverables; and record delay reasons/extension requests. They cannot reassign, change the authoritative task/assignment due date, edit another member's assignment, delete, or perform final close/approval without separate authority.
4. Team membership does not expose task assignments or private assignment updates. A task assignment does not create project-team membership. Published plan visibility does not create either relationship.
5. Project-team access is time-bounded: `start_date <= current_date`, `end_date IS NULL OR end_date >= current_date`, and no revocation. Revocation takes effect within the approved maximum 60-second protected-request freshness window (sooner when invalidation is available). Assignment access similarly requires a currently active, non-revoked assignment.
6. Parent visibility never automatically grants child visibility. Each child table checks its own relationship and sensitivity. A link row never grants access to its target by itself.
7. RLS is row-level, not column-level. Use safe views or trusted server endpoints with explicit column allowlists; reject forbidden fields in writes. Never expose `SELECT *` for mixed-sensitivity records.

## 3. Table-by-table policy matrix

### 3.1 PLANS

**Relationship:** self-reference via `parent_plan_id`; annual → quarterly → monthly hierarchy. One annual plan per year; child hierarchy and period compatibility must be validated.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All committee plans | Exact delegated scope | All committee plans | Published rows only (`M-PUB`) |
| INSERT | Allow | Delegated create only | Allow | Deny |
| UPDATE | Allow | Delegated update only | Allow within workflow | Deny |
| Publish / approve / archive | Allow | Exact delegated action | Corresponding action permission + workflow | Deny |
| DELETE | Deny hard delete; archive | Deny | Deny | Deny |

**Field/workflow controls:** Members receive only publication-safe plan fields (title, plan type, year/period, safe summary, publication state/date, parent display reference). Draft notes, internal planning commentary, admin metadata, and unpublished content are excluded. Validate hierarchy and period relationships on insert/update; publication is a separate transition. Preserve history and actor attribution.

### 3.2 PLAN_OBJECTIVES

**Relationship:** belongs to exactly one `plan_id`; optional self-parent via `parent_objective_id`. Objective hierarchy and chronology must be valid.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All committee objectives | Exact delegated scope | All committee objectives | Published objective only when its parent plan is published (`M-PUB`) |
| INSERT / UPDATE | Allow | Delegated action only | Allow | Deny |
| Publish / approve / archive | Allow | Exact delegated action | Corresponding action permission + workflow | Deny |
| DELETE | Deny; archive | Deny | Deny | Deny |

**Field/workflow controls:** A Member cannot infer an unpublished child objective from a published parent. Return only safe objective fields. Enforce parent-plan visibility and objective publication state together. Changing `plan_id`, parent objective, hierarchy, or status requires authorized workflow validation.

### 3.3 OBJECTIVE_KPIS

**Relationship:** each KPI belongs to one `objective_id`.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | Operational KPI definitions | Deny under published-plan exception |
| INSERT / UPDATE | Allow | Delegated action only | Allow with planning update authority | Deny |
| Archive | Allow | Delegated archive only | Archive permission | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Field/workflow controls:** KPI definition metadata (name, unit, target, calculation method) is distinct from measurements. A Member's plan/objective read permission does not expose KPI definitions or target internals by implication. If a future product decision exposes selected KPI definitions, it must be a safe explicit view, not inherited access. Validate that KPI objective belongs to the same committee plan scope.

### 3.4 KPI_MEASUREMENTS

**Relationship:** append-only historical measurements for one `objective_kpi_id`; includes `measured_at`, `actual_value`, `recorded_by`, and optional `source_ref`.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated sensitive/reporting scope | Authorized operational measurement scope | Deny |
| INSERT | Allow through trusted recorder | Exact delegated action | Allow with measurement-record permission | Deny |
| UPDATE | Correct only through audited correction workflow | Exact delegated correction workflow | No silent overwrite; correction workflow only | Deny |
| DELETE | Deny; preserve history | Deny | Deny | Deny |

**Field/workflow controls:** append-only by default. Corrections create a new correction event/version with actor, reason, and timestamp; do not overwrite historical values. Never include measurements or measurement history in the Member published-plan view. `recorded_by` is server-derived, never trusted from request input.

### 3.5 PROJECTS

**Relationship:** committee-scoped project; `project_manager_member_id` references a member. Projects may link to plans/objectives and own milestones, updates, and deliverables.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | All committee projects | Active team member (`M-TEAM`) or own active task assignee with permitted task-context projection (`M-ASSIGNEE`) |
| INSERT | Allow | Delegated create only | Allow | Deny |
| UPDATE | Allow | Delegated update only | Allow with planning update authority | Deny based on team membership/assignment alone |
| Publish / approve / archive | Allow | Exact delegated action | Corresponding action permission + workflow | Deny |
| DELETE | Deny; archive/cancel | Deny | Deny | Deny |

**Field/workflow controls:** enforce committee scope. Team members see non-sensitive project profile fields only; exclude internal risk notes, restricted fields, private member details, evaluation material, and restricted document content. A task assignee may see only the non-sensitive context necessary for their assigned task. Project-manager status alone is not an implicit technical permission; administrative actions still require the relevant permission. Validate date/status transitions and audit changes.

### 3.6 PROJECT_PLAN_LINKS

**Relationship:** typed many-to-many link between `project_id` and `plan_id`; prevent duplicate links.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Committee operational scope | Only if project is `M-TEAM` and the linked plan itself is visible under the published-plan rule |
| INSERT / UPDATE / unlink | Allow | Exact delegated link-management action | Planning link-management permission | Deny |
| DELETE | Deny hard delete; use audited unlink/archive if modeled | Deny unless explicit unlink workflow | Deny unless explicit unlink workflow | Deny |

**Controls:** a visible plan does not reveal the project; a visible project does not reveal an unpublished plan. Both endpoints must independently pass their own scope checks. Do not allow link creation to bypass either endpoint's committee boundary.

### 3.7 PROJECT_OBJECTIVES

**Relationship:** typed many-to-many link between `project_id` and `objective_id`; unique pair.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Committee operational scope | Only through an active team project (`M-TEAM`), and objective visibility is rechecked |
| INSERT / UPDATE / unlink | Allow | Exact delegated action | Planning link-management permission | Deny |
| DELETE | Deny hard delete | Deny | Deny | Deny |

**Controls:** link visibility is not target visibility. Team members see only the non-sensitive objective context needed by the project; if objective/plan is unpublished or otherwise restricted, do not leak restricted fields. Member-wide published-objective access does not reveal the linked project.

### 3.8 PROJECT_TEAM_MEMBERSHIPS

**Relationship:** `project_id` + `member_id`, role, `start_date`, `end_date`; historical membership and revocation retained.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated IAM/operations scope | Committee operational membership administration | Own membership only; do not enumerate team private data |
| INSERT | Allow | Explicit delegated team-management action | Allow with project team-management permission | Deny |
| UPDATE / end / revoke | Allow | Exact delegated action | Allow; record reason and actor | Deny |
| DELETE | Deny; revoke/end instead | Deny | Deny | Deny |

**Controls:** membership writes require team-management permission; member cannot self-add or self-extend. Enforce non-overlapping/valid dates and project committee scope. A membership is active only within its date window and until revocation. Revocation blocks future requests within 60 seconds. Team roster exposure should be limited to necessary public-in-project fields, not private member profile data.

### 3.9 PROJECT_MILESTONES

**Relationship:** belongs to one `project_id`; includes due date, status, and completion timestamp.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Committee operational scope | Active project team (`M-TEAM`) |
| INSERT / UPDATE / status transition | Allow | Exact delegated action | Planning update permission + valid transition | Deny |
| DELETE | Deny; archive/cancel | Deny | Deny | Deny |

**Controls:** team members are read-only. Only authorized project operators can change due dates, milestone status, or completion. Validate `completed_at` against status transition and retain history.

### 3.10 PROJECT_UPDATES

**Relationship:** append-style project progress log; `project_id`, `update_text`, `progress_value`, `created_by`, `created_at`.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Committee operational scope | Active project team (`M-TEAM`) |
| INSERT | Allow | Exact delegated action | Planning update permission | Deny from team membership alone |
| UPDATE | Correct through audited correction workflow | Exact delegated correction action | Correction workflow only | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Controls:** append-only; actor and timestamp are server-derived. Team members may read non-sensitive progress entries but cannot add project-wide updates solely because they are team members. Assignment-specific execution notes belong in `TASK_UPDATES`, not this table.

### 3.11 PROJECT_DELIVERABLES

**Relationship:** belongs to `project_id`; optional `document_id` points to central Documents Management.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT metadata | All | Delegated scope | Committee operational scope | Active project team (`M-TEAM`) |
| SELECT document content | According to document policy | According to exact delegated/document policy | According to document policy | Only if document confidentiality and access rules independently permit |
| INSERT / update / submit / approve | Allow | Exact delegated action | Project deliverable permission + workflow | Deny via this project-level table |
| DELETE | Deny; archive/withdraw through workflow | Deny | Deny | Deny |

**Controls:** project team visibility does not override `DOCUMENTS.confidentiality_level`, document access rules, or version access. Task-assignee submissions are recorded against the assignee's task/assignment workflow and document links; do not grant write access to this project-level table without an explicit assignment-aware relation in the approved schema.

### 3.12 TASKS

**Relationship:** central task record; may have project, meeting, or program typed links. Task-level status is separate from each assignee's assignment status.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | Committee operational scope | Only if active assignee (`M-ASSIGNEE`); project-team membership alone is insufficient |
| INSERT | Allow | Exact delegated create | Allow | Deny |
| UPDATE task-wide fields | Allow | Exact delegated update | Planning task-management permission | Deny |
| Reassign / change authoritative due date | Allow with audit/workflow | Exact delegated action | Task-management permission + workflow | Deny |
| Final close / approve / archive | Allow | Exact delegated action | Corresponding permission + workflow | Deny unless separate explicit authority |
| DELETE | Deny; cancel/archive | Deny | Deny | Deny |

**Field/workflow controls:** assignee may see task title, description, status, authoritative due date, priority, and safe linked project context needed for execution. Exclude other assignees' identities/assignments/private notes and restricted linked context. Do not accept client-supplied committee, owner, creator, assignee, or scope values as authorization evidence.

### 3.13 TASK_ASSIGNMENTS

**Relationship:** one independently tracked assignment per `task_id` + `member_id`; assignment has its own `assignment_status`, `due_date`, and completion data. The authoritative task due date and assignment due date are both protected from assignee edits.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | Committee operational scope | Own active assignment only |
| INSERT / assign / reassign | Allow | Exact delegated assignment action | Task assignment-management permission | Deny |
| UPDATE assignment status | Allow | Exact delegated action | Task assignment-management permission | Own assignment only, through allowed transitions |
| UPDATE member/task/due date/assignment ownership | Allow with audit | Exact delegated action | Assignment-management permission + workflow | Deny |
| Final close / approve | Allow | Exact delegated action | Corresponding permission + workflow | Deny |
| DELETE | Deny; revoke/close through workflow | Deny | Deny | Deny |

**Controls:** derive `member_id` from the authenticated account; do not trust request body. Assignment must be active, within its effective dates, and not revoked. Assignee may update only the status field through the allowed transition set; any delay reason or extension request is submitted as an append-only update/request, not by changing `due_date`.

### 3.14 TASK_PROJECT_LINKS

**Relationship:** typed `task_id` → `project_id`; replaces the project arm of the former polymorphic context link.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Committee operational scope | Own active task assignee; show safe linked project context |
| INSERT / update / unlink | Allow | Exact delegated link-management action | Task/project link-management permission | Deny |
| DELETE | Deny hard delete | Deny | Deny | Deny |

**Controls:** task assignee receives only the safe project context permitted by the approved task rule. This link does not grant project-team membership, project-wide mutation, other tasks, or private project data. The linked project must still be within committee scope and pass sensitive-field checks.

### 3.15 TASK_MEETING_LINKS

**Relationship:** typed `task_id` → `meeting_id`.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Committee operational scope | Own active task assignee only when meeting context is independently safe/authorized |
| INSERT / update / unlink | Allow | Exact delegated action | Task-context link-management permission | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Controls:** assignment does not make the user a meeting participant or expose minutes/attendance/other meeting records. Linked meeting data must pass Meetings & Approvals scope separately; return only the minimal safe context required for the task. If target authorization cannot be established, suppress target details and deny link traversal.

### 3.16 TASK_PROGRAM_LINKS

**Relationship:** typed `task_id` → `program_id`.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Committee operational scope | Own active task assignee only when training context is independently safe/authorized |
| INSERT / update / unlink | Allow | Exact delegated action | Task-context link-management permission | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Controls:** task assignment does not create trainee enrollment or training-team membership. Training program/session data must pass Training Management scope separately; expose only the minimum task context. No access to trainee records, attendance, evaluations, or certificates by link traversal alone.

### 3.17 TASK_UPDATES

**Relationship:** belongs to `task_assignment_id`; execution/progress updates, deliverable submissions, delay reasons, and extension requests. Author and timestamp are immutable server-derived values.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | Operational task scope, subject to private-field rules | Own assignment updates only |
| INSERT | Allow | Exact delegated action | Task administration permission | Own active assignment only |
| UPDATE | Audited correction only | Exact delegated correction | Audited correction only | No mutation of submitted history; append a correction/follow-up |
| DELETE | Deny | Deny | Deny | Deny |

**Controls:** Member may append execution text, progress, deliverable reference, delay reason, or extension request for their own active assignment. Do not allow edits to another assignee's updates or project-wide updates. Keep status, reason, attachment/document access, and extension decision separate. An extension request does not change the due date until an authorized decision updates the authoritative date.

### 3.18 TASK_STATUS_HISTORY

**Relationship:** append-only history of task-level `old_status`, `new_status`, `changed_by`, and `changed_at`.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | Committee task administration scope | Own active task assignee may see safe task-level status history only |
| INSERT | Trusted transition only | Exact delegated workflow | Authorized task transition only | Deny direct insert |
| UPDATE / DELETE | Deny; append correction event | Deny | Deny | Deny |

**Controls:** insert is generated by the trusted workflow, not a client write. `changed_by` and time are server-derived. History of other tasks is not exposed to project-team members merely through team membership.

### 3.19 TASK_ASSIGNMENT_STATUS_HISTORY

**Relationship:** append-only history per `task_assignment_id`; distinct from task-level status history.

| Operation | Super Admin | System Admin | Deputy Admin | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | Committee assignment administration scope | Own assignment history only |
| INSERT | Trusted transition only | Exact delegated workflow | Authorized assignment transition only | Deny direct insert |
| UPDATE / DELETE | Deny; append correction event | Deny | Deny | Deny |

**Controls:** generated automatically by the assignment-status transition service. Assignee can see only their own history. Other project-team members cannot enumerate it. Actor, old/new status, timestamp, and transition reason are immutable.

## 4. Permission-key mapping (catalog vocabulary)

The following are action families, not automatic grants. Use the exact keys already defined in `PERMISSION-CATALOG-v1.0.md`; do not create coarse blanket grants or infer one action from another.

| Table family | Required action keys |
|---|---|
| Plans / objectives | `planning.view`, `planning.create`, `planning.update`, `planning.publish`, `planning.approve`, `planning.archive` |
| KPI definitions / measurements | Planning view/update plus a separately scoped KPI measurement record permission; Member exception never applies |
| Projects / milestones / project updates / deliverables | Project view/create/update/publish/approve/archive and the corresponding deliverable/document permission |
| Team memberships | Explicit project team membership management action; never infer from project update |
| Tasks / assignments / typed task links | Task view/create/update plus assignment-management action; assignment status transition is a narrow assignee self-service operation |
| Task updates / histories | Own-assignment update permission and trusted history append operation; no direct history mutation |

Deputy Admin's approved broad operational role remains subject to exact action keys, record scope, workflow, and sensitivity. System Admin requires explicit delegation per operation. Direct user-to-permission grants remain unsupported in v1.

## 5. Audit, field, and workflow invariants

- Server derives actor, member, committee, creator, and audit identity from verified authentication/session context. Client-supplied actor/member/owner fields are ignored or rejected.
- Audit privileged changes to plans, objectives, KPIs, project ownership/management, team membership, task assignment/reassignment, due-date changes, status transitions, archive/publish/approve, deliverable access, and sensitive read/download events.
- Audit entries record actor, action, target, outcome, timestamp, and minimal before/after values. Never store passwords, tokens, synthetic Auth identifiers, or secrets.
- Use append-only history for project/task/assignment progress and status. No ordinary role may rewrite history.
- Archive/cancel/withdraw rather than hard-delete. Avoid cascading deletes across historical relationships; use RESTRICT or explicit archival workflows.
- Confidentiality and safe-column rules are applied independently to linked documents and linked module records.
- Membership/assignment revocation must be checked on every protected request; cache age must never exceed 60 seconds. Sensitive actions require a fresh authorization decision.
- RLS predicates must avoid recursive policy cycles. Prefer non-exposed `private` helper contracts already defined in Authorization Architecture v1.0; do not deploy helpers during this documentation increment.

## 6. Cross-table denial tests required

- Published plan/objective SELECT must not expose `PROJECTS`, `TASKS`, KPI definitions, or KPI measurements.
- Active project membership must not expose `TASK_ASSIGNMENTS`, `TASK_UPDATES`, assignment history, restricted documents, sensitive evaluations, or unrelated projects.
- Task assignment must not expose other members' assignments/updates or make the assignee a project-team member, meeting participant, trainee, or document owner.
- A typed task link must not grant target-table access. Target scope is independently evaluated.
- A visible deliverable row must not bypass document confidentiality, document version permissions, or storage authorization.
- Revoked/expired project membership or task assignment must stop returning rows within the approved 60-second ceiling.
- Attempts to change `project_id`, `plan_id`, `objective_id`, `task_id`, `member_id`, `created_by`, `changed_by`, assignment owner, due dates, or status outside the authorized workflow must be denied.

## 7. Implementation gates

- Resolve `auth.uid()` to exactly one active `trhub.user_accounts.auth_subject`; derive `member_id` server-side.
- All protected operations pass through the trusted server-side gateway. Client Data API stays disabled unless equivalent enforcement is proven.
- Use safe views or trusted endpoints with explicit column lists. RLS alone does not protect columns.
- Build executable tests with isolated synthetic fixtures before policy/grant migration.
- Do not apply live Supabase policies, grants, helper functions, schema changes, Auth changes, users, sessions, or seed changes as part of this matrix work.
- Table/column details that are not present in the approved logical dictionary must be resolved during Physical Database Design; do not invent columns to make a policy fit.
