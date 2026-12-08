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


## 8. Training Management — table-by-table RLS record-scope matrix

**Approved module baseline:** Training Management v1.0; 18 entities. This section translates the approved logical entities and previously approved workflows into row/field access boundaries. It does not add entities or change the workflow.

### 8.1 Module-wide role and workflow rules

| Actor | Training Management scope |
|---|---|
| Super Admin | Full module authority, including the attendance-correction exception and sensitive audit/correction records. |
| System Admin | No blanket access. Only the exact Training Management actions and records explicitly delegated by Super Admin; never infer access from the role label. |
| Deputy Admin | Broad operational authority within committee scope: create, view, update, publish, approve, and archive operational training records, subject to sensitive-field, workflow, and document restrictions. |
| Member | Own, assigned, participating, or explicitly shared scope only. No trainee registration or self-service enrollment. A Member linked as a trainee may see only their own permitted training records. |
| External trainee / external trainer | No account or direct system access is created by the TRAINEES/TRAINERS record. Access is through authorized committee operators unless a separate future identity/access design is approved. |
| Public visitor | No access to Training Management tables. Public survey responses, if enabled, remain isolated in Surveys Management. |

**Action notation:** SA = Super Admin; SY = System Admin with exact active delegation; DA = Deputy Admin with the matching operational action and committee scope; M-OWN = own linked trainee/member record; M-ASSIGNED = explicitly assigned trainer/evaluator or other authorized training work; M-PARTICIPANT = enrolled participant's own program/session scope; — = deny. DELETE is denied for all roles; use archive, revoke, or controlled correction workflows.

**Approved workflow constraints carried forward:**
- Preserve the three approved program types; do not add or reinterpret program types in the RLS layer. Delivery mode remains `In_Person`, `Online`, or `Hybrid`.
- Preserve the approved audience categories (Committee Members, Entity Members, External) as targeting/scope data; audience eligibility does not itself create enrollment.
- Enrollment is manually created by authorized Admin/Deputy operators, individually or through controlled bulk import. No trainee self-registration and no waitlist. Preserve the six approved enrollment states and their approved transitions; do not invent extra states or transitions in policy code.
- A trainee is a separate record from a committee Member and from a user account. `TRAINEES.member_id` is nullable; external trainees have no login.
- Attendance values remain `Present`, `Absent`, `Late`, and `Excused`. Attendance is saved directly per session. Present + Late count toward attendance metrics; Excused is excluded. Preserve who originally recorded attendance.
- Only Super Admin may correct attendance after initial save. Every correction requires a reason and an immutable before/after correction log.
- Session evaluation and final program evaluation remain separate and identity-linked. One optional survey may be linked to a session and a separate final survey to the program; survey response access is independently enforced by Surveys Management.
- Certificates are not added as a new Training table in this matrix; certificate/document access remains governed by the approved separate scope and central Documents Management.

### 8.2 TRAINING_PROGRAMS

**Relationship:** root training program; owns sessions, enrollments, and program-trainer links.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All committee programs | Explicitly delegated program scope | All committee programs | Published/visible programs targeted to the Member's audience, plus own enrolled programs |
| INSERT / UPDATE | Allow | Exact delegated action | Allow with training create/update permission | Deny |
| Publish / approve / archive | Allow | Exact delegated action | Matching permission + valid workflow | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Field controls:** Members receive only published program details and safe registration/schedule information relevant to their audience or own enrollment. Hide draft content, internal planning notes, restricted partner details, import data, and administrative fields. Program visibility does not create an enrollment. Enforce registration windows and capacity in the trusted workflow; do not treat RLS as a substitute for transactional capacity checks.

### 8.3 TRAINERS

**Relationship:** trainer profile; `member_id` is nullable. Internal trainers may link to a committee Member; external trainers do not require a user account.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated trainer scope | All operational trainer profiles | Own linked internal-trainer profile, or safe public-in-program profile when assigned/participating |
| INSERT / UPDATE | Allow | Exact delegated action | Allow with trainer-management permission | Deny |
| Activate / deactivate / archive | Allow | Exact delegated action | Matching permission + workflow | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Field controls:** Expose only name, category, relevant professional profile, and approved contact channel to users with a valid program/session relationship. Personal contact details and internal notes remain restricted to authorized training operators. A `member_id` link does not grant IAM access or expose the Member's account/profile. An external trainer record never creates a login.

### 8.4 TRAINER_SPECIALTIES

**Relationship:** child records of `TRAINERS`; multiple specialties may belong to one trainer.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | All operational specialties | Only where the parent trainer profile is visible |
| INSERT / UPDATE | Allow | Exact delegated action | Trainer-profile management permission | Deny |
| DELETE | Deny; deactivate/archive parent detail | Deny | Deny | Deny |

**Controls:** Parent trainer visibility is required but not sufficient to reveal other private trainer fields. No independent access by guessing `trainer_id`.

### 8.5 TRAINER_QUALIFICATIONS

**Relationship:** child records of `TRAINERS`; optional `document_id` references central Documents Management.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT metadata | All | Delegated scope | Operational qualification metadata | Only approved qualification summary needed for a visible trainer |
| SELECT linked document | Per document policy | Per exact delegation + document policy | Per document policy | Only if document policy independently allows |
| INSERT / UPDATE | Allow | Exact delegated action | Trainer-profile management permission | Deny |
| DELETE | Deny; archive detail | Deny | Deny | Deny |

**Controls:** The row never bypasses `DOCUMENTS.confidentiality_level`, document access rules, version authorization, or storage authorization. Do not expose storage keys.

### 8.6 TRAINER_EXPERIENCES

**Relationship:** child records of `TRAINERS`; records role, organization, description, and period.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Operational experience records | Only approved experience summary for a visible trainer |
| INSERT / UPDATE | Allow | Exact delegated action | Trainer-profile management permission | Deny |
| DELETE | Deny; archive detail | Deny | Deny | Deny |

**Controls:** A visible trainer card may expose a safe summary; private internal notes or personal data are not inherited through the parent relationship.

### 8.7 TRAINER_CERTIFICATIONS

**Relationship:** child records of `TRAINERS`; optional `document_id` references a central document.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT metadata | All | Delegated scope | Operational certification metadata | Approved certification summary for a visible trainer |
| SELECT linked document | Per document policy | Per exact delegation + document policy | Per document policy | Only if document policy independently allows |
| INSERT / UPDATE | Allow | Exact delegated action | Trainer-profile management permission | Deny |
| DELETE | Deny; archive detail | Deny | Deny | Deny |

**Controls:** Certification metadata does not grant access to the underlying file. Central document confidentiality and version/storage checks remain mandatory.

### 8.8 PROGRAM_TRAINERS

**Relationship:** typed many-to-many link between `TRAINING_PROGRAMS` and `TRAINERS`; includes trainer role.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | All operational program-trainer links | Only for a visible/enrolled program or own linked internal-trainer assignment |
| INSERT / UPDATE / remove assignment | Allow | Exact delegated assignment action | Program trainer-management permission | Deny |
| DELETE | Deny hard delete; end/revoke assignment through workflow | Deny | Deny | Deny |

**Controls:** A link grants only the trainer's assigned program scope. It does not grant access to trainee contact data, attendance mutation, evaluations, other programs, or project/committee records. External trainers have no direct login by virtue of this link.

### 8.9 TRAINING_SESSIONS

**Relationship:** belongs to one `program_id`; session delivery mode is independent of program delivery mode.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | All committee sessions | Own enrolled-program sessions; or sessions in explicitly shared/assigned scope |
| INSERT / UPDATE | Allow | Exact delegated action | Training session-management permission | Deny |
| Publish / cancel / reschedule | Allow | Exact delegated action | Matching permission + valid workflow | Deny |
| DELETE | Deny; cancel/archive | Deny | Deny | Deny |

**Field controls:** Members receive safe schedule, delivery mode, venue/meeting URL, and session status only for a visible program in which they are enrolled or explicitly included. Hide draft sessions and internal operational notes. A program's visibility alone does not reveal unpublished sessions.

### 8.10 SESSION_TRAINERS

**Relationship:** assigns trainers to a specific `session_id`; includes trainer role.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | All operational session-trainer assignments | Own internal-trainer assignment, or safe trainer list for own enrolled session |
| INSERT / UPDATE / remove assignment | Allow | Exact delegated action | Session trainer-management permission | Deny |
| DELETE | Deny hard delete; revoke/end assignment | Deny | Deny | Deny |

**Controls:** Session assignment is narrower than program assignment. It does not expose other sessions, trainee lists, attendance edits, or evaluation records. External trainer records remain non-authenticated.

### 8.11 TRAINEES

**Relationship:** separate person record; nullable `member_id` links a committee Member when applicable. No trainee login is created.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated trainee-data scope | Operational trainee records needed for training administration | Own record only when `member_id` matches the authenticated Member |
| INSERT / UPDATE | Allow | Exact delegated action | Trainee registration/management permission | Deny |
| Archive / merge duplicate | Allow with audit | Exact delegated action | Matching permission + controlled workflow | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Field controls:** Trainee contact data is sensitive. Members see only their own safe profile fields, never other trainees. An internal Member's linked trainee row does not expose their user account, credentials, or unrelated member data. External trainees are inaccessible to direct end users.

### 8.12 ENROLLMENTS

**Relationship:** one enrollment per `(program_id, trainee_id)`; exactly six approved states, no waitlist.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | All committee enrollments | Own enrollment only |
| INSERT / register | Allow | Exact delegated enrollment action | Authorized manual registration permission | Deny |
| UPDATE state / administrative fields | Allow | Exact delegated action | Enrollment-management permission + approved transition | Deny |
| Cancel / withdraw / archive | Allow | Exact delegated action | Matching workflow permission | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Controls:** Members cannot self-enroll, change enrollment status, or alter registration timestamps. Capacity, registration window, duplicate enrollment, and six-state transition rules are enforced transactionally in the trusted service. Enrollment visibility does not expose other trainees in the same program.

### 8.13 TRAINEE_IMPORT_BATCHES

**Relationship:** controlled bulk-import batch; records uploader, source file, status, and import time.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated import scope | Training import operators | Deny |
| INSERT / upload / process | Allow | Exact delegated import action | Bulk trainee-import permission | Deny |
| UPDATE status / retry / finalize | Allow | Exact delegated action | Import workflow permission | Deny |
| DELETE | Deny; cancel/archive batch | Deny | Deny | Deny |

**Controls:** Batch file metadata and imported personal data are restricted. Source files are handled through approved storage/document controls; never expose raw storage keys. Import permission does not grant data export permission. Record uploader and processing actor server-side.

### 8.14 TRAINEE_IMPORT_ROWS

**Relationship:** child of one `batch_id`; includes row number, raw data, validation status, matched trainee, and error message.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated import scope | Authorized import operators only | Deny |
| INSERT / validate / match | Trusted import workflow | Exact delegated import action | Bulk import workflow permission | Deny |
| UPDATE validation result / match | Trusted import workflow | Exact delegated action | Controlled import correction workflow | Deny |
| DELETE | Deny; retain audit/history | Deny | Deny | Deny |

**Controls:** `raw_data` and `error_message` may contain personal data and must never be returned to ordinary Member views. A matched trainee reference does not grant access to the trainee record. Do not allow client-side editing of trusted validation or match outcomes.

### 8.15 ATTENDANCE

**Relationship:** one attendance row per `(session_id, trainee_id)`; initial attendance is saved directly per session.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated attendance scope | Committee attendance operators; assigned session trainers only to the minimum required roster/attendance view | Own attendance only when linked trainee/member record matches |
| INSERT initial attendance | Allow | Exact delegated attendance-entry action | Authorized attendance-entry permission | Deny |
| UPDATE after initial save | Correction workflow only | Deny | Deny | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Controls:** enforce `UQ(session_id, trainee_id)` and verify the trainee has an enrollment in the same program as the session. Initial recorder and timestamp are server-derived and immutable. Values are only `Present`, `Absent`, `Late`, or `Excused`. Present + Late count; Excused is excluded from attendance metrics. Only Super Admin can correct a saved record, and only through the correction workflow below. Assigned trainers are read-only.

### 8.16 ATTENDANCE_CORRECTION_LOG

**Relationship:** append-only before/after log for a corrected `attendance_id`; correction reason is mandatory.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Deny unless a future explicit security review authorizes a narrow non-audit projection | Deny | Deny |
| INSERT | Trusted Super Admin correction workflow only | Deny | Deny | Deny |
| UPDATE / DELETE | Deny; append a new correction event if a correction is required | Deny | Deny | Deny |

**Controls:** only Super Admin may initiate attendance correction. Require a non-empty reason and preserve old status, new status, corrected_by, and corrected_at. Actor/time are server-derived. This is a protected audit record; Deputy Admin and System Admin do not receive audit access by implication.

### 8.17 PERFORMANCE_EVALUATION_CRITERIA

**Relationship:** shared criterion definitions used by trainee performance evaluations; active flag controls availability.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Delegated scope | Operational criteria | Only criteria necessary to understand own evaluation, when exposed through a safe projection |
| INSERT / UPDATE / activate / deactivate | Allow | Exact delegated action | Training evaluation-criteria management permission | Deny |
| DELETE | Deny; deactivate | Deny | Deny | Deny |

**Controls:** changing a criterion does not rewrite historical evaluation meaning. Preserve the criterion snapshot/relationship required by the approved evaluation record; any missing snapshot mechanics are resolved in Physical Design, not invented in RLS. No Member may alter criteria.

### 8.18 TRAINEE_PERFORMANCE_EVALUATIONS

**Relationship:** identity-linked evaluation for one trainee and program; optional `session_id` distinguishes session evaluation from final program evaluation; evaluator attribution is retained.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated evaluation scope | Operational evaluation records; sensitive evaluator notes only with separate explicit permission or when the Deputy is the assigned evaluator | Own evaluation only when trainee is linked to authenticated Member; safe result projection |
| INSERT | Allow | Exact delegated evaluation action | Authorized evaluator/assessment workflow | Deny |
| UPDATE / submit / approve | Allow | Exact delegated action | Assigned evaluator or matching evaluation workflow permission | Deny |
| DELETE | Deny; invalidate/void through audited workflow | Deny | Deny | Deny |

**Controls:** keep session evaluation separate from final program evaluation. An assigned trainer/evaluator may access only the evaluation work explicitly assigned to them. Members may not view another trainee's evaluation or private evaluator notes. External trainees have no direct account access. Survey responses linked to a session/program are not exposed through this table; Surveys Management independently enforces respondent identity/anonymity and response permissions.

### 8.19 TRAINEE_PERFORMANCE_SCORES

**Relationship:** child score rows linking one evaluation to one criterion; includes score and notes.

| Operation | SA | SY | DA | Member |
|---|---|---|---|---|
| SELECT | All | Exact delegated scope | Operational score scope; private notes remain restricted | Own score/result only through safe projection |
| INSERT | Trusted evaluation workflow | Exact delegated evaluation action | Assigned evaluator/authorized assessment workflow | Deny |
| UPDATE | Audited correction/reopen workflow only | Exact delegated correction workflow | Audited correction/reopen workflow only | Deny |
| DELETE | Deny | Deny | Deny | Deny |

**Controls:** validate that the criterion belongs to the evaluation's allowed criteria set. Do not expose notes merely because the Member can view their final score. Preserve identity, evaluator, and timestamps; history/correction mechanics must be explicit in the trusted workflow.

## 9. Training cross-table and field-security invariants

1. A visible program does not automatically expose all trainees, enrollments, attendance, import batches, evaluations, or trainer private details.
2. An enrollment grants only the trainee's own program/session participation scope. It does not grant access to other participants or the complete program administration workspace.
3. A program-trainer link grants only assigned trainer scope. A session-trainer link grants only the specific session scope. Neither grants trainee-data mutation or attendance correction.
4. Internal trainer `member_id` linkage is not an IAM grant. External trainers and trainees have no login through their Training records.
5. `TRAINEES.member_id` is resolved server-side from the authenticated Member relationship; clients cannot forge another person's trainee link.
6. Every child table independently checks its parent scope. Guessed UUIDs, joins, counts, filters, and storage URLs must not reveal inaccessible records.
7. Documents linked from trainer qualifications/certifications are independently checked by Documents Management, including confidentiality level, access rules, version, and storage object.
8. Survey links are not authorization grants. Session and final program surveys use Surveys Management policies; anonymous response identity must remain separated.
9. Attendance correction is a protected Super Admin-only workflow with mandatory reason and append-only before/after record. Neither System Admin nor Deputy Admin can correct attendance.
10. Enrollment capacity, registration dates, duplicate prevention, and allowed status transitions require transactional server validation; do not rely on row policies alone.
11. No Training table grants data export. Report/export remains Super Admin only under the approved global boundary.
12. Hard DELETE is denied. Use archive, cancellation, withdrawal, revocation, or audited invalidation according to each workflow.

## 10. Training permission-key mapping

Use the existing catalog vocabulary and the exact permission keys defined there. These action families are not blanket grants:

| Table family | Required action families |
|---|---|
| Programs / sessions | `training.view`, `training.create`, `training.update`, `training.publish`, `training.approve`, `training.archive` |
| Trainers / trainer details / program and session trainer links | Training view/update plus explicit trainer assignment/profile-management actions, if present in the catalog; missing granular keys are recorded for Physical Design/catalog reconciliation, not silently invented here |
| Trainees / enrollments | Training view/create/update plus explicit trainee-registration/enrollment actions; Member self-registration remains denied |
| Import batches / rows | Explicit bulk-import action, separately delegated; never infer export permission |
| Attendance | Explicit attendance-entry action; correction is Super Admin-only and not delegated to System Admin or Deputy Admin |
| Evaluation criteria / evaluations / scores | Training view/update plus explicit evaluator assignment/assessment actions; sensitive evaluator notes require separate explicit permission |
| Correction log | Super Admin protected correction/audit action only |

Deputy Admin's approved broad operational role applies within committee scope and workflow. System Admin requires exact active Super Admin delegation. Member scope remains own/assigned/participating/shared. Direct grants cannot exceed the grantor's delegation ceiling.

## 11. Training implementation and unresolved physical-design details

- Preserve the approved six enrollment states and no-waitlist rule; the logical dictionary records the count but does not enumerate the literal labels. The existing approved workflow's exact labels/transitions must be carried verbatim into CHECK constraints/tests during Physical Design; do not invent alternatives.
- Preserve the approved three program types. The logical dictionary names `program_type` but does not enumerate its literal values; carry the approved values from the Training workflow decision record into the physical constraint without broadening the set.
- The logical dictionary's `evaluator` field does not specify whether it is a user-account or member reference. Resolve its exact FK target during Physical Design; RLS must bind it to the authenticated actor and assigned evaluation, not trust client input.
- No extra certificate table or trainer/trainee login model is introduced by this matrix.
- Any safe column projection, evaluator-note separation, import-file storage authorization, and append-only correction enforcement must be implemented in trusted server endpoints/views plus RLS; RLS alone is not column-level security.
- Do not deploy policies, grants, helpers, migrations, schema changes, seed data, Auth settings, accounts, or sessions as part of this documentation increment.

## 12. Evaluation & Performance Management — table-by-table RLS and record-scope matrix

**Approved logical scope:** 16 entities in Evaluation & Performance Management v1.0. This module covers member evaluations, committee KPIs/reviews, project/program evaluations, impact measurement, annual reviews, and actionable recommendations. It is distinct from Training Management trainee/session scoring.

### 12.1 MEMBER_EVALUATION_CRITERIA
Shared criterion definitions: criterion_name, description, display_order, weight_percentage, is_active.
- SELECT: Super Admin all; System Admin exact delegated scope; Deputy Admin operational criteria view; Member safe criteria projection only when needed to explain own released result.
- INSERT/UPDATE/activate/deactivate: Super Admin; System Admin exact delegation; Deputy Admin only with explicit criteria-management permission; Member deny.
- DELETE: deny for all; deactivate instead.
- Preserve historical criterion definition and applied weight snapshots; edits apply prospectively.

### 12.2 MEMBER_EVALUATION_PERIODS
Monthly period with period_year, period_month, start_date, end_date, submission_deadline, status; unique year/month.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational period view; Member safe period dates/status only where relevant to own evaluation.
- INSERT/UPDATE/open/close: Super Admin; System Admin exact delegated period-management action; Deputy Admin explicit period-management permission; Member deny.
- DELETE: deny; close/archive. Period visibility does not grant access to other Members' evaluations.

### 12.3 MEMBER_PERFORMANCE_EVALUATIONS
One monthly evaluation per member_id and period_id; fields include evaluator, status, comments, final_score, approved_at.
- SELECT: Super Admin all; System Admin exact active delegation; Deputy Admin deny by default, except explicit assigned workflow and safe fields; Member own approved/released result only.
- INSERT/assign evaluator/update/score/submit/approve: Super Admin; System Admin exact delegated action; Deputy Admin deny unless separately and explicitly delegated for this sensitive workflow; Member deny.
- Reopen/invalidate: controlled workflow, explicit permission, mandatory reason, prior/new versions. DELETE denied; audited void only.
- Monthly evaluation is mandatory. Only authorized Administration and Committee Chair evaluate/approve; System Admin requires exact delegation. Members cannot self-evaluate, create, edit, submit, approve, reopen, or add evaluator comments. Own result projection excludes drafts, private comments, and other Members' data.

### 12.4 MEMBER_EVALUATION_SCORES
Child rows: evaluation_id, criterion_id, score (1..10), weighted_score, applied_weight, notes.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin deny by default except explicit assigned evaluation/safe fields; Member own released score projection only.
- INSERT/UPDATE: trusted evaluation workflow and exact delegation; Deputy Admin only if explicitly assigned/delegated; Member deny.
- DELETE denied; correction/reopen workflow only. Validate criterion belongs to evaluation; preserve applied weight and weighted result; hide private notes from Member.

### 12.5 MEMBER_EVALUATION_WEIGHTS
Per-evaluation criterion weights and weight_snapshot.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin deny by default; Member no direct table access.
- INSERT/UPDATE: trusted evaluation workflow; System Admin exact delegated action; Deputy Admin only explicit assignment/delegation; Member deny.
- DELETE denied. Completed evaluation weights must total exactly 100%; snapshots are immutable after completion.

### 12.6 COMMITTEE_PERFORMANCE_INDICATORS
Committee KPI definitions: indicator_name, definition, unit, source, calculation_method, frequency, target nullable, status.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational definitions; Member published/approved definitions only.
- INSERT/UPDATE/deactivate: Super Admin; System Admin exact delegation; Deputy Admin explicit KPI-management permission; Member deny.
- DELETE denied; deactivate/version. Definition changes never reinterpret prior measurements.

### 12.7 COMMITTEE_KPI_MEASUREMENTS
Historical measurements: indicator_id, period_id (UUID FK to MEMBER_EVALUATION_PERIODS), actual_value, target_snapshot, source_ref, recorded_by, measured_at. Each KPI measurement uses the canonical monthly committee period.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational measurement scope; Member published/approved aggregate projection only.
- INSERT: authorized Super Admin/System Admin delegation/Deputy KPI-entry permission.
- UPDATE: audited correction workflow only; DELETE denied.
- Actor/time server-derived; preserve source and target snapshots; corrections append history, not overwrite. No raw restricted evidence for Members.

### 12.8 COMMITTEE_PERFORMANCE_REVIEWS
Monthly committee review: period_id (UUID FK to MEMBER_EVALUATION_PERIODS), summary, challenges, recommendations, prepared_by, status, approved_by. Each review uses the same canonical monthly period record.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational review scope; Member approved/published review only.
- INSERT/prepare: Super Admin, delegated System Admin, or explicitly permitted Deputy Admin.
- UPDATE/submit/approve: exact workflow authority; preparer and approver separately attributed; no self-approval without separate approval authority.
- DELETE denied; archive/void with audit. Drafts/internal deliberations restricted.

### 12.9 PROJECT_EVALUATIONS
Project evaluation: project_id, evaluator, quality, goal_achievement, schedule_performance, outcomes, recommendations, status.
- SELECT/INSERT/UPDATE/submit/approve: Super Admin; System Admin exact delegation; Deputy Admin deny by default unless specifically delegated and assigned; Member deny.
- Restricted to authorized Administration and Committee Chair. Project-team membership/task assignment does not grant evaluation access. DELETE denied; audited void only.

### 12.10 PROGRAM_EVALUATIONS
Program evaluation: program_id, evaluator, trainer_quality, content_quality, delivery_quality, outcomes, recommendations, status.
- SELECT/INSERT/UPDATE/submit/approve: Super Admin; System Admin exact delegation; Deputy Admin deny by default unless specifically delegated and assigned; Member deny.
- Training enrollment, trainer assignment, attendance, or survey participation grants no evaluation access. Survey responses remain under Surveys Management. DELETE denied; audited void only.

### 12.11 IMPACT_MEASUREMENT_PLANS
Impact plan may cover a project, a program, or both. Physical relationships use typed junction tables IMPACT_PLAN_PROJECT_LINKS and IMPACT_PLAN_PROGRAM_LINKS; fields include methodology, baseline, followup_schedule, status, owner.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational plans in committee scope; Member published summary, or own assigned operational plan.
- INSERT/UPDATE/status: Super Admin, exact delegated System Admin, or Deputy Admin with impact-plan permission.
- DELETE denied; archive. Every plan must have at least one valid typed project/program link; both link types may coexist. Related project/program visibility alone does not expose the plan.

### 12.12 IMPACT_INDICATORS
Child of plan_id; name, definition, unit, target nullable.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational scope; Member published indicators for visible plans.
- INSERT/UPDATE: Super Admin, exact delegated System Admin, or Deputy Admin with indicator-management permission.
- DELETE denied; deactivate/archive. Parent scope checked independently; preserve historical definition/target snapshots.

### 12.13 IMPACT_MEASUREMENTS
Child of indicator_id; actual_value, measured_at, source, sample_size, evidence_document_id nullable.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational scope; Member published/approved aggregate only.
- INSERT: authorized measurement-entry workflow; UPDATE audited correction only; DELETE denied.
- Documents independently pass Documents Management authorization. Preserve source/history; recorder and timestamp are server-derived.

### 12.14 IMPACT_FOLLOW_UPS
Child of plan_id; planned_at, owner, findings, status, completed_at.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational scope; assigned Member sees own follow-up, others published summary only.
- INSERT/UPDATE/complete: authorized operators; assigned Member may submit progress/findings only for own assigned follow-up through its workflow.
- DELETE denied; cancel/archive with audit. Owner assignment does not grant plan/indicator administration or access to other follow-ups.

### 12.15 ANNUAL_PERFORMANCE_REVIEWS
Annual analytical review: year, summary, achievements, challenges, plan_achievement, recommendations, status.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin deny by default except explicit preparation assignment; Member approved/published summary only.
- INSERT/prepare/UPDATE: authorized Super Admin/System Admin delegation or explicitly assigned preparer.
- Approve/publish: separate explicit approval authority. DELETE denied; audited void/archive only.
- This is not merely an average score. Publishing summary does not disclose underlying private monthly evaluations.

### 12.16 PERFORMANCE_RECOMMENDATIONS
Actionable recommendation: source_type/source_id, recommendation, assigned_member_id nullable, status, due_date, linked_task_id nullable.
- SELECT: Super Admin all; System Admin exact delegation; Deputy Admin operational scope; assigned Member own recommendation and safe linked-task context only.
- INSERT/assign/reassign/close/cancel: authorized Super Admin/System Admin delegation/Deputy operational permission.
- Assigned Member may submit progress on own recommendation only; cannot reassign, change source/owner/due date, or close.
- DELETE denied; cancel/archive. Source links and task links do not grant access to source entity or task; each target module independently authorizes access.



### 12.17 IMPACT_PLAN_PROJECT_LINKS (typed relationship table)
Relationship row linking one impact plan to one project using real FKs: plan_id and project_id; unique pair (plan_id, project_id).
- SELECT: Super Admin all; System Admin exact delegated scope; Deputy Admin operational impact-plan scope; Member only when the linked plan is published or explicitly assigned to them, with safe relationship fields.
- INSERT/UPDATE/DELETE: Super Admin; exact delegated System Admin; Deputy Admin only with impact-plan management permission. No Member writes.
- Validate both the impact-plan scope and project scope. This link does not grant access to project internals or evaluation records. Use RESTRICT/no hard deletion for historical references.

### 12.18 IMPACT_PLAN_PROGRAM_LINKS (typed relationship table)
Relationship row linking one impact plan to one training/program record using real FKs: plan_id and program_id; unique pair (plan_id, program_id).
- SELECT: Super Admin all; System Admin exact delegated scope; Deputy Admin operational impact-plan scope; Member only when the linked plan is published or explicitly assigned to them, with safe relationship fields.
- INSERT/UPDATE/DELETE: Super Admin; exact delegated System Admin; Deputy Admin only with impact-plan management permission. No Member writes.
- Validate both the impact-plan scope and program scope. This link does not grant access to training records, trainee data, or program evaluations. Use RESTRICT/no hard deletion for historical references.

## 13. Evaluation & Performance cross-table and field-security invariants

1. Member monthly evaluations are mandatory; enforce one evaluation per Member and period. Only authorized Administration and Committee Chair evaluate/approve; System Admin requires exact active Super Admin delegation.
2. Members cannot self-evaluate, create, edit, submit, approve, reopen, or add evaluator comments. Member sees own released/approved result through a safe projection only; no other Member's records, drafts, private comments, or restricted evaluator data.
3. Reopening requires dedicated permission, mandatory reason, immutable prior/new versions, actor/time attribution, and central AUDIT_LOG event. No hard deletion.
4. Scores are 1–10. Applied weights and snapshots are preserved; completed evaluation weights total exactly 100%.
5. Criteria changes apply prospectively. Historical criterion definitions, weights, weighted scores, and final results remain reproducible.
6. Project/program evaluations are restricted to authorized Administration and Committee Chair. Project-team membership, task assignment, training enrollment, trainer assignment, attendance, and survey participation confer no access.
7. KPI measurements preserve target_snapshot, source, recorder, and measurement time; corrections append history.
8. Committee performance reviews are monthly; preparer and approver separately attributed. Draft deliberations remain restricted; Members see published output only.
9. Impact plan/indicator/measurement/follow-up children independently validate parent scope. An impact plan must link to at least one project and/or program through typed IMPACT_PLAN_PROJECT_LINKS and IMPACT_PLAN_PROGRAM_LINKS; both link types may coexist. Linked evidence documents independently pass Documents Management authorization.
10. Annual performance review is analytical, not merely an average. Publishing summary does not disclose underlying private monthly evaluations.
11. Recommendations do not grant access to their source or linked task. Assigned Members update only own permitted progress; reassignment, source/owner/due-date changes, and closure require separate authority.
12. evaluator, prepared_by, approved_by, recorded_by, actor IDs, timestamps, ownership, and status transitions are validated/derived by trusted server workflows, never trusted from client input.
13. Every child independently checks parent and actor scope. Guessed UUIDs, joins, filters, counts, aggregates, and relationship traversal must not leak restricted records.
14. No hard DELETE for evaluation history, scores, KPI measurements, reviews, project/program evaluations, impact measurements, annual reviews, or recommendation history. Use archive, cancellation, void, or append-only correction.
15. System Admin is exact-delegation only. Deputy Admin broad operational scope does not imply sensitive member/project/program evaluations or private evaluator comments.
16. Sensitive evaluation, approval, correction, reopen, publication, and assignment events are recorded in immutable AUDIT_LOG; Member projections never expose audit internals.

## 14. Evaluation & Performance permission-key mapping

Use exact keys already present in the permission catalog. The following are action families, not permission-key literals. If a granular key is absent, record it for catalog reconciliation/Physical Design; do not invent or silently reuse a broader key.

| Table family | Required action families |
|---|---|
| Member criteria / periods | View, criteria management, period management/open/close |
| Member evaluations / scores / weights | Safe own-result view, evaluate, assign evaluator, score, submit, approve, reopen, audited correction |
| Committee indicators / KPI measurements | View definitions, manage indicators, record measurements, correct measurements |
| Committee performance reviews | Prepare, update, submit, approve, publish |
| Project / program evaluations | View, evaluate, submit, approve, audited void |
| Impact plans / indicators / measurements / follow-ups | View, manage plans, manage indicators, record/correct measurements, manage follow-ups |
| Annual performance reviews | Prepare, update, approve, publish |
| Performance recommendations | Create, assign, update progress, reassign, close/cancel |

**Role boundary:** Super Admin has full module authority. System Admin has only exact active Super Admin delegation. Deputy Admin has broad operational authority within committee scope but no implied access to sensitive member/project/program evaluations or private evaluator comments. Member access is own released result, published committee outputs, explicitly assigned impact follow-up/recommendation progress, and independently authorized linked task context.

## 15. Evaluation & Performance Physical Design constraints (not SQL implementation)

- Preserve the exact 16 approved core entities. The approved Master Database Design also requires two typed relationship tables for impact-plan links: IMPACT_PLAN_PROJECT_LINKS and IMPACT_PLAN_PROGRAM_LINKS; these are supporting relation tables, not a change to the 16 core entities.
- Evaluator/preparer/approver fields do not have uniformly specified FK targets. Resolve actor FKs against approved IAM in Physical Design; never trust client-supplied actor references.
- IMPACT_MEASUREMENT_PLANS may cover a project, a program, or both. Implement the approved typed junction tables IMPACT_PLAN_PROJECT_LINKS and IMPACT_PLAN_PROGRAM_LINKS with real FKs and unique pairs. Enforce at least one link per plan transactionally; never use an unconstrained polymorphic FK.
- PERFORMANCE_RECOMMENDATIONS.source_type/source_id is a logical polymorphic reference. Resolve to typed FK links or explicit constrained nullable FKs before SQL.
- Define exact lifecycle labels/transitions for periods, evaluations, KPI measurements/reviews, project/program evaluations, impact plans/follow-ups, annual reviews, and recommendations from approved workflow records. Do not invent status values here.
- COMMITTEE_KPI_MEASUREMENTS and COMMITTEE_PERFORMANCE_REVIEWS both reference MEMBER_EVALUATION_PERIODS through period_id; this is the approved canonical monthly-period relationship.
- Preserve score range 1–10 and completed weight total 100%. Store weighted/final scores as NUMERIC(5,2), rounding once at the final calculation/storage boundary using PostgreSQL NUMERIC rounding; retain source criterion scores and applied-weight snapshots.
- Store numeric KPI/impact targets, snapshots, and actual values as NUMERIC(18,6). The indicator `unit` defines interpretation; preserve source measurement precision on insert and round only for display/reporting.
- Snapshot historical criteria, weights, KPI targets/definitions, and source context so later edits cannot rewrite prior results.
- RLS is not column-level security. Member-safe results and published aggregates require safe views/RPCs/trusted projections excluding comments, drafts, private notes, raw evidence, and audit metadata.
- Documentation only; do not deploy policies, grants, helpers, migrations, schema, seed data, Auth settings, accounts, or sessions in this increment.


## EPM physical-design ownership decision — 2026-12-08
- Approved owner semantics: the owner of an impact measurement plan and the owner of an impact follow-up are committee Members.
- Physical mapping: logical `owner` becomes `owner_member_id UUID NOT NULL` -> `trhub.members(id)`, `ON DELETE RESTRICT`, for both EPM entities. Ownership alone does not grant access; role, committee, record, field, and workflow checks remain mandatory.
- This is a design-only decision. No live policy or database change was made.


## EPM measurement-unit catalog — approved decision (2026-12-08)
- Approved initial vocabulary: COUNT, PERCENTAGE, HOURS, DAYS, EGP, SCORE, OTHER (OTHER requires a custom unit label).
- Future units may be added through system settings using a controlled `MEASUREMENT_UNITS` lookup/catalog. Only Super Admin may manage catalog entries; System Admin and Deputy Admin have read-only access. Referenced units cannot be hard-deleted; deactivate instead.
- KPI/impact indicator unit references the catalog. Unit changes must not silently reinterpret historical values; block changes once measurements exist or use an audited version/change workflow. Numeric values remain NUMERIC(18,6), without implicit conversion.
- Design only; no live RLS policies or database objects changed.


## EPM baseline and follow-up access rules — approved design (2026-12-08)
- `IMPACT_BASELINE_MEASUREMENTS` is a supporting table. Access is restricted to the same authorized EPM impact-management scope as its parent plan and indicator; validate that the indicator belongs to the same plan. A baseline row never grants access to its plan, indicator, evidence document, or other measurements.
- One baseline record per (plan, indicator); numeric value NUMERIC(18,6), measured_at required, source required, optional non-negative sample_size, optional evidence document. No hard delete or silent overwrite; correction/version history is governed by the EPM immutable-history workflow.
- The logical `followup_schedule` is represented by multiple independent `IMPACT_FOLLOW_UPS` rows, not JSON. Each occurrence is separately authorized. Naming a Member as owner does not independently grant read/write access.
- Member access to baseline/follow-up rows remains denied unless a separate explicitly approved safe projection/permission is defined. All live policies remain untouched.


### 15. Impact Measurement Plan lifecycle and record authorization
The `IMPACT_MEASUREMENT_PLANS` workflow uses only these approved states: `Draft`, `Under_Review`, `Approved`, `Active`, `On_Hold`, `Completed`, `Cancelled`, `Archived`. Allowed transitions are strictly:
- Draft -> Under_Review.
- Under_Review -> Draft or Approved.
- Approved -> Active or Cancelled.
- Active -> On_Hold, Completed, or Cancelled.
- On_Hold -> Active or Cancelled.
- Completed -> Archived.
- Cancelled -> Archived.

Only Super Admin or Deputy Admin with the exact EPM plan action permission may perform the corresponding operation within committee scope; System Admin requires exact active Super Admin delegation. Members do not create, edit, submit, review, approve, activate, hold, complete, cancel, or archive plans. Member access remains denied unless a separate explicitly approved safe projection/record relationship is defined; a linked project/program, named owner, baseline, or follow-up does not independently grant plan access.

All transitions execute through trusted server workflow validation, append status history with actor and timestamp, and require a reason for return to Draft, hold, cancellation, and exceptional administrative action. Completed and Cancelled plans can only transition to Archived; no direct reopening/restart. Hard DELETE is denied. Archival retains all child history and links. These labels and transitions apply only to IMPACT_MEASUREMENT_PLANS and must not be copied to IMPACT_FOLLOW_UPS or other EPM workflows.


### 16. Impact Follow-up lifecycle and record authorization
`IMPACT_FOLLOW_UPS` uses approved presentation states `Scheduled`, `In_Progress`, `Completed`, `Overdue`, and `Cancelled`. `Overdue` is derived, not manually writable: show it when `planned_at < current_timestamp` and the persisted state is not `Completed` or `Cancelled`. Persist only `Scheduled`, `In_Progress`, `Completed`, or `Cancelled`; expose the derived state through a trusted projection.
- Allowed persisted transitions: `Scheduled -> In_Progress` or `Cancelled`; `In_Progress -> Completed` or `Cancelled`. A scheduled item past its planned time is displayed as Overdue; starting it changes the persisted state to In_Progress but does not erase the missed planned date. An overdue item remains displayed as Overdue until completion/cancellation; progress updates do not clear the derived state. Do not permit clients to set/clear it.
- Completed and Cancelled are terminal; no direct reopening. Any exceptional correction requires a separately approved audited workflow with before/after history. Cancellation requires a reason; completion requires required findings/completion data. Actor and timestamp are server-derived. Hard DELETE is denied.
- Only Super Admin or Deputy Admin with the exact EPM follow-up action permission may administer follow-ups within committee scope; System Admin requires exact active Super Admin delegation. An assigned owner may submit only the explicitly permitted progress update for their own active follow-up; owner designation alone does not grant SELECT or general mutation rights. Parent plan visibility and project/program links do not automatically grant follow-up access. Child and evidence access are checked independently.
- These labels apply only to `IMPACT_FOLLOW_UPS`; do not copy Impact Measurement Plan statuses here.


### 17. Impact Measurement lifecycle and record authorization
`IMPACT_MEASUREMENTS` uses exactly: `Draft`, `Submitted`, `Needs_Correction`, `Verified`, `Rejected`, `Superseded`.
- Allowed transitions: `Draft -> Submitted`; `Submitted -> Needs_Correction/Verified/Rejected`; `Needs_Correction -> Submitted`; `Verified -> Superseded` only after its replacement measurement is verified. Rejected and Superseded are terminal; rejected records are never reopened, and a new attempt requires a new record.
- Only an authorized reviewer other than the recorder/submitter may verify a measurement. Enforce separation of duties server-side; deny self-verification even if the actor has general review permissions. Actor, timestamps, status, and history are trusted-server controlled.
- Only Verified records may contribute to confirmed impact results/reports. Exclude every other lifecycle state from confirmed calculations.
- Unverified corrections use an authorized workflow with retained history and reason. Correcting a Verified value requires a new linked measurement record. The old Verified record remains current until the replacement is Verified; only then may the old record become Superseded. No silent overwrite.
- Rejection requires a reason; Needs_Correction requires reviewer instructions/reason; supersession must reference its verified replacement. No hard DELETE. Measurement/evidence access requires independent indicator, plan, committee, record, and document scope checks; a linked indicator or document alone does not grant access.
- Super Admin or Deputy Admin with exact EPM measurement review permission may review within committee scope; System Admin requires exact active Super Admin delegation. Recorders may submit within their explicitly authorized scope but cannot verify their own submission. Members have no general access merely because they are the measurement subject or indicator owner.


## 18. Consolidated remaining EPM lifecycle authorization matrix — approved 2026-12-08
The following workflow definitions are table-specific. All status writes, actors, timestamps, and history are trusted-server controlled; client-supplied state/actor/time is never authorization evidence.

| Workflow | Persisted lifecycle / derived state | Critical authorization and history rules |
|---|---|---|
| MEMBER_EVALUATION_PERIODS | Scheduled, Open, Closed, Cancelled, Archived | Super Admin; exact System Admin delegation; Deputy explicit period permission. Members read safe dates/status only. No reopen; late corrections use evaluation reopen workflow. |
| MEMBER_PERFORMANCE_EVALUATIONS | Existing labels Open, In_Progress, Closed, Reopened | Sensitive Administration/Chair workflow; Deputy no default access. Reopen only with dedicated permission, reason, and immutable versions. Member sees own approved/released safe projection only. |
| MEMBER_EVALUATION_CRITERIA | Existing is_active boolean; no status column | Catalog activation/deactivation restricted; edits prospective; preserve criterion snapshots. |
| MEMBER_EVALUATION_SCORES / WEIGHTS | Inherit parent evaluation workflow; no independent status | Trusted workflow only; closed snapshots immutable; completed weights total 100%. |
| COMMITTEE_PERFORMANCE_INDICATORS | Draft, Active, Inactive, Archived | Super Admin; exact delegated System Admin; Deputy explicit KPI-management permission. Members see approved/published definitions only. Version changes; preserve history. |
| COMMITTEE_KPI_MEASUREMENTS | Draft, Submitted, Needs_Correction, Verified, Rejected, Superseded | Recorder cannot verify own measurement; only Verified counts in confirmed reporting; corrections create linked replacement; preserve target snapshot/source. |
| COMMITTEE_PERFORMANCE_REVIEWS | Draft, Submitted, Needs_Correction, Approved, Rejected, Archived | Preparer/approver separately attributed; self-approval denied by default; only Approved may be published through separate permission. |
| PROJECT_EVALUATIONS | Draft, Submitted, Needs_Correction, Approved, Rejected, Superseded | Restricted Administration/Chair review; project/team membership grants no access; approved correction uses linked replacement. |
| PROGRAM_EVALUATIONS | Draft, Submitted, Needs_Correction, Approved, Rejected, Superseded | Restricted Administration/Chair review; enrollment/trainer/attendance/survey participation grants no access; approved correction uses linked replacement. |
| IMPACT_INDICATORS | Draft, Active, Inactive, Archived | Parent plan must be Approved/Active for activation; deactivation retains history; unit/meaning changes require versioning. |
| ANNUAL_PERFORMANCE_REVIEWS | Draft, In_Progress, Submitted, Needs_Correction, Approved, Published, Archived | Assigned preparation; separate approval/publication authority; Members see safe summary only after Published. |
| PERFORMANCE_RECOMMENDATIONS | Draft, Open, In_Progress, Blocked, Completed, Cancelled, Archived; Overdue derived | Assigned Member may submit own progress only; cannot reassign/change due date/source/close; linked task status/access is independent. |

**Transition enforcement:** Apply the exact transition graphs in section 16 of the physical-design register. No client-side status writes, hard deletes, or generic status inheritance. For all rows, validate identity, exact action permission, committee scope, record relationship, field allowlist, workflow preconditions, and audit event. System Admin requires exact active Super Admin delegation. Deputy permissions remain granular. Members receive only the specific safe/own-record operations listed above.

**Publication boundary:** Closed, Approved, or Completed does not automatically imply Member visibility. Annual reviews and committee reviews require explicit publication where specified; member evaluations require approval/release and safe projection. KPI/impact reports include only Verified current measurements.

**Derived overdue:** For follow-ups and recommendations only, overdue is a trusted derived presentation when due time has passed and the persisted state is nonterminal. It is not a writable status and must not be used to bypass transition checks.


## 19. Immutable EPM history/version access controls — approved 2026-12-08
- The four supporting tables are `EPM_RECORD_HISTORY`, `EPM_RECORD_VERSIONS`, `EPM_CORRECTION_LINKS`, and `EPM_EVALUATION_VERSION_DETAILS`. They are not general-purpose audit browsing tables.
- History and version rows use exactly one typed FK to their EPM business subject. Do not use unconstrained `entity_type/entity_id` polymorphic references. Correction links reference version IDs and the trusted workflow verifies same version chain and same typed record family.
- Direct client INSERT/UPDATE/DELETE is denied on all four tables. Trusted workflow functions/triggers are the only writers. UPDATE/DELETE of immutable rows is denied; corrections use appended versions/events.
- SELECT is inherited from the exact underlying record's permission, committee scope, field sensitivity, workflow state, and linked evidence/document scope. A user cannot discover a restricted record by enumerating history/version IDs or correction links.
- Super Admin may perform authorized oversight; System Admin needs exact active Super Admin delegation; Deputy Admin needs exact EPM permission within committee scope. Member evaluation history/details remain at least as restricted as the parent evaluation; Members see only their own approved/released safe projection and never evaluator comments or restricted evidence.
- History event actor and timestamps are server-derived. Snapshots redact secrets and store only allowlisted business fields. Correction lineage never grants access.
- Atomic correction workflow locks prior and replacement records, validates state and permission, writes replacement snapshot/event/link, and supersedes the prior record only after replacement verification/approval in one transaction. If the replacement is rejected, the prior approved/verified record remains current.
- A failed step rolls back all writes. Concurrent replacements must serialize; only one current approved/verified version may remain per applicable lineage.


## 20. PERFORMANCE_RECOMMENDATIONS typed-source authorization — approved 2026-12-08
- Exactly one source FK is populated from the approved set: member performance evaluation, committee performance review, project evaluation, program evaluation, or annual performance review. The source kind is derived from the populated typed FK; do not persist an unconstrained polymorphic `source_type + source_id` pair.
- Creation validates the exact source record exists, belongs to the same committee scope, and is in its own approved eligible state: member evaluation `Closed`; committee review `Approved`; project evaluation `Approved`; program evaluation `Approved`; annual review `Approved` or `Published`.
- Recommendation creation permission does not grant access to the source. The actor must independently have permission to use that source; restricted member-evaluation comments/scores must not be copied or exposed.
- Reading a recommendation cannot reveal restricted source contents. Show only an authorized safe label/reference or a non-disclosing unavailable marker.
- Source FK is immutable after creation. Wrong-source correction requires cancellation with reason and a new recommendation linked to the correct source.
- `linked_task_id` is a separate typed relationship. Task assignment, task visibility, project/program membership, and source visibility do not independently grant recommendation access.
- Source and recommendation RLS are evaluated independently against exact committee scope, role, permission, field sensitivity, and workflow state. Source archiving does not delete or retarget the recommendation.
- Source FKs use `ON DELETE RESTRICT`; source-to-recommendation lookup indexes do not grant SELECT access.


## 21. EPM cross-module typed FK authorization — confirmed logical targets (2026-12-08)
- EPM project references target `PROJECTS(id)`; program references target `TRAINING_PROGRAMS(id)`; evidence references target `DOCUMENTS(id)`; linked execution tasks target `TASKS(id)`. These are typed same-schema relationships, not polymorphic identifiers.
- A valid FK proves record existence only. Every operation must independently validate committee scope, actor permission, field sensitivity, and source-record authorization.
- Project visibility/team membership does not grant access to its EPM evaluation or impact plan. Program trainer/trainee/enrollment/attendance participation does not grant access to a program evaluation or impact plan.
- A document's existence or attachment/link to a project/program does not grant access to its contents. EPM evidence access must be checked against the document's own confidentiality level, document access rules, and the user's exact EPM record scope.
- Access to a linked task never grants access to its recommendation or the recommendation's source. Recommendation and task authorization remain independent.
- Cross-module parent tables must be created before EPM FK migrations; use `ON DELETE RESTRICT` for historical references. Final physical parent DDL and local RLS tests remain required before executable migrations.


## 22. Impact Plan minimum-link invariant — approved transactional enforcement (2026-12-08)
- Every persisted impact plan must have at least one row across `IMPACT_PLAN_PROJECT_LINKS` and `IMPACT_PLAN_PROGRAM_LINKS) at transaction commit. Project-only, program-only, and combined plans are valid; zero-link plans are invalid.
- Enforce through server-owned PostgreSQL constraint triggers declared `DEFERRABLE INITIALLY DEFERRED` over plan writes and INSERT/UPDATE/DELETE on both link tables. Validate old and new parent plan IDs on reassignment.
- Removing one link is permitted only when another valid link remains. Removing the final link must fail and roll back the transaction.
- Validation must check same-committee scope for each linked project/program. FK existence does not imply authorization or scope validity.
- Serialize validation per parent plan to prevent concurrent transactions from jointly removing the final valid links. Verify with concurrency tests.
- Trigger helpers are internal trusted code with pinned safe search_path and narrowly reviewed execution/ownership privileges. Clients cannot invoke a bypass helper directly.
- Link-table RLS and plan RLS remain independent. Having or seeing a link does not grant visibility into the plan, project, or program.
- This is a design approval only; trigger DDL, local tests, and any migration remain pending. Live Supabase is unchanged.


## 23. EPM actor identity versus Member identity — APPROVED (2026-12-08)
- A human actor is identified by `user_accounts.id`; the Member being evaluated, assigned, or owning a record is identified by `members.id`.
- This distinction applies even when the acting account is linked to a Member through `user_accounts.member_id`. Account ID and Member ID are never interchangeable.
- Actor/account FKs and Member subject/owner/assignee FKs are independently checked. RLS uses the authenticated account for permission decisions and the Member record for business scope/ownership rules.
- Actor IDs and event timestamps are server-controlled. Clients cannot choose, forge, or rewrite them.
- Historical FKs use ON DELETE RESTRICT; disable/archive identities rather than deleting referenced accounts or Members.
- Approved autonomous event representation: constrained `actor_kind` (`User`, `System`, `Service`) plus nullable `actor_user_id`; User requires a valid account FK, System/Service requires NULL. No fake account and no polymorphic actor ID.
- This design approval does not authorize DDL application or live policy changes; implementation and tests remain pending.
