# IAM Authorization Acceptance Tests — proposal v0.1

**Status:** Test specification only. These are not executable policy tests yet. No RLS policies or database grants are installed. Run through trusted API/database paths using isolated synthetic accounts and records.

## A. Role baseline
| ID | Scenario | Expected |
|---|---|---|
| IAM-001 | Active Super Admin accesses an authorized system setting | Allow; audit event recorded |
| IAM-002 | System Admin accesses a global security setting without delegated permission | Deny |
| IAM-003 | Deputy Admin requests IAM roles or account lifecycle operation | Deny |
| IAM-004 | Deputy Admin requests audit log | Deny |
| IAM-005 | Member requests committee-wide member directory | Deny |
| IAM-006 | Member requests own permitted profile fields | Allow |
| IAM-007 | Member has no active role or permission | Deny by default |
| IAM-008 | Inactive role or inactive permission is assigned | Deny |
| IAM-009 | Revoked role or direct permission grant is used | Deny |
| IAM-010 | User has multiple active roles | Only explicit permission union, still subject to record/field scope and deny rules |

## B. Deputy Admin operational scope
| ID | Scenario | Expected |
|---|---|---|
| IAM-011 | Deputy Admin views operational record in authorized module 2–9 scope | Allow |
| IAM-012 | Deputy Admin accesses unrelated/private record without assignment, participation, ownership, or share | Deny |
| IAM-013 | Deputy Admin attempts account creation, password reset, role assignment, session revocation, or global settings | Deny |
| IAM-014 | Deputy Admin attempts export | Deny |
| IAM-015 | Deputy Admin attempts audit-log access | Deny |
| IAM-016 | Deputy Admin accesses private evaluation answers without explicit evaluator/reviewer authorization | Deny |
| IAM-017 | Deputy Admin accesses survey respondent identity without explicit authorization | Deny |

## C. Record scope and IDOR protection
| ID | Scenario | Expected |
|---|---|---|
| IAM-018 | Member reads own record | Allow permitted fields |
| IAM-019 | Member substitutes another member UUID in request path/body | Deny; no data leakage |
| IAM-020 | Assigned user reads assigned record | Allow |
| IAM-021 | Assignment is revoked, then user retries | Deny |
| IAM-022 | Participant reads record for own participation | Allow permitted fields only |
| IAM-023 | User reads record explicitly shared with them | Allow within share scope |
| IAM-024 | Share expires or is revoked, then user retries | Deny |
| IAM-025 | Client changes owner_id, member_id, assignee, or scope field during update | Deny |
| IAM-026 | User inserts a record owned by another user | Deny |

## D. Permission lifecycle and escalation
| ID | Scenario | Expected |
|---|---|---|
| IAM-027 | Grantor attempts to grant permission above delegation ceiling | Deny |
| IAM-028 | Direct user permission is revoked | Deny on next protected request under defined freshness strategy |
| IAM-029 | Direct user grant has expired | Deny |
| IAM-030 | User assigns Super Admin to self/another user without authority | Deny |
| IAM-031 | Legacy iam.accounts.manage is used during migration to granular keys | No implicit privilege expansion; compatibility explicitly defined |
| IAM-032 | Disabled, locked, or archived account performs protected request | Deny |

## E. API/RLS behavior
| ID | Scenario | Expected |
|---|---|---|
| IAM-033 | Unauthenticated request to protected data | Deny |
| IAM-034 | Authenticated role without application permission | Deny |
| IAM-035 | UPDATE without matching SELECT scope | No row mutation; explicit API denial |
| IAM-036 | UPDATE changes row scope to unauthorized owner/assignee | Deny by resulting-row check |
| IAM-037 | Client queries view over protected tables | Underlying RLS enforced; no definer bypass |
| IAM-038 | Client attempts privileged endpoint; service credential must not be present client-side | Deny |
| IAM-039 | User-editable Auth metadata claims admin role | Must not grant authorization |
| IAM-040 | Role/permission revoked while old JWT remains valid | Sensitive operation rechecks current authorization/session state |

## F. Public survey boundary
| ID | Scenario | Expected |
|---|---|---|
| IAM-041 | Public visitor opens published survey with valid public token | Allow intended public survey fields only |
| IAM-042 | Public visitor submits to published survey | Allow validated submission fields only |
| IAM-043 | Public visitor reads draft/unpublished survey | Deny |
| IAM-044 | Public visitor enumerates submissions or respondent identities | Deny |
| IAM-045 | Expired, revoked, or malformed survey token | Deny |

## G. Field-level and audit requirements
| ID | Scenario | Expected |
|---|---|---|
| IAM-046 | Ordinary operational user reads member record | Only approved non-sensitive fields returned |
| IAM-047 | User without evaluation permission requests private evaluator notes | Deny |
| IAM-048 | User without identity privilege requests identifiable survey response | Deny |
| IAM-049 | User reads private document without explicit share | Deny |
| IAM-050 | Sensitive operation succeeds or fails | Audit actor/action/target/outcome; never passwords, tokens, or secrets |

## Test execution requirements
- Use isolated synthetic accounts and fixture records only.
- Include one account per technical role and cases with multiple roles.
- Verify API response and database state after attempted writes.
- Assert denied requests do not leak row existence or sensitive fields.
- Run after every policy/helper change and before any grant is enabled.
- Keep live project unchanged until this suite is executable and passes.

## H. Approved audit-log boundary
| ID | Scenario | Expected |
|---|---|---|
| IAM-051 | System Admin requests audit log | Deny |
| IAM-052 | Deputy Admin requests audit log | Deny |
| IAM-053 | Member requests audit log | Deny |
| IAM-054 | Super Admin requests audit log | Allow; access is audited where feasible |


## I. Deputy Admin operational authority (approved design)
| ID | Scenario | Expected |
|---|---|---|
| IAM-055 | Deputy Admin creates, views, updates, publishes, approves, or archives a normal operational record in modules 2–9 within committee scope | Allow; audit event recorded |
| IAM-056 | Deputy Admin performs the same action on a record outside committee scope or without a required record relationship | Deny |
| IAM-057 | Deputy Admin attempts account, role, permission, credential, or session administration | Deny |
| IAM-058 | Deputy Admin attempts global settings or audit-log access | Deny |
| IAM-059 | Deputy Admin attempts data export | Deny |
| IAM-060 | Deputy Admin requests private evaluation answers, survey respondent identity, or restricted documents without a separate explicit sensitive-data authorization | Deny |
| IAM-061 | Deputy Admin publishes a public survey | Allow only when required validation/approval workflow is satisfied; public visitor sees published survey fields only |


## J. Member self-service profile editing (approved design)
| ID | Scenario | Expected |
|---|---|---|
| IAM-062 | Member views own profile | Allow only own profile and approved visible fields |
| IAM-063 | Member updates own approved contact/phone field | Allow; validate and audit change |
| IAM-064 | Member submits an update to another member's profile | Deny; no data leakage or mutation |
| IAM-065 | Member attempts to change member code/ID, official membership reference, join date, organizational position, membership/account status, technical role, or permission | Deny; no field mutation |
| IAM-066 | Member attempts to change official full name through ordinary self-service edit | Deny; route through authorized administrator process |
| IAM-067 | Member submits extra protected fields alongside an allowed phone update | Reject protected fields; do not silently accept unauthorized field changes |


## K. System Admin delegated technical administration (approved design)
| ID | Scenario | Expected |
|---|---|---|
| IAM-068 | System Admin performs a member-profile operation explicitly delegated by Super Admin | Allow within the exact delegated operation and data scope; audit event recorded |
| IAM-069 | System Admin creates/disables an account without the corresponding explicit permission | Deny |
| IAM-070 | System Admin resets a password without explicit reset-password delegation | Deny |
| IAM-071 | System Admin attempts to create, assign, modify, or elevate a Super Admin account/role | Deny |
| IAM-072 | System Admin attempts to grant permissions above its delegation ceiling | Deny |
| IAM-073 | System Admin requests audit log or committee data export | Deny |
| IAM-074 | System Admin attempts session revocation or security-sensitive global settings | Deny |
| IAM-075 | System Admin changes an explicitly delegated non-security setting | Allow only for that setting; audit event recorded |
| IAM-076 | Super Admin revokes a System Admin delegation and System Admin retries | Deny on next protected request under the defined authorization-freshness strategy |

## L. Granular permission key behavior
| ID | Scenario | Expected |
|---|---|---|
| IAM-077 | A role has `planning.view` but not `planning.update`; it attempts an update | Deny |
| IAM-078 | A role has `training.update` but not `training.publish`; it attempts to publish | Deny |
| IAM-079 | A role has `meetings.view` but not `meetings.approve`; it attempts approval | Deny |
| IAM-080 | A role has `documents.create` but no `documents.publish`; it attempts publication | Deny |
| IAM-081 | A role has `communication.create` but no `communication.publish`; it attempts publication | Deny |
| IAM-082 | A role has `surveys.update` but no `surveys.publish`; it attempts publication | Deny |
| IAM-083 | Deputy Admin performs each ordinary operation in modules planning/training/evaluation/meetings/documents/communication/surveys within committee scope | Allow only for the corresponding granular key and workflow state |
| IAM-084 | Deputy Admin attempts any IAM, audit, export, session, or sensitive-data operation without separately approved authority | Deny |
| IAM-085 | Member requests a record outside ownership, assignment, participation, attendee/trainee, or explicit-share scope | Deny |
| IAM-086 | Member updates own allowlisted contact fields | Allow |
| IAM-087 | Member updates protected identity, membership, role, permission, status, or organizational-position fields | Deny |
| IAM-088 | System Admin uses a technical/admin permission not explicitly delegated by Super Admin | Deny |
| IAM-089 | System Admin attempts delegation above own ceiling or Super Admin elevation | Deny |
| IAM-090 | Any role has a view key but no matching create/update/publish/approve/archive key | Deny the ungranted action |
| IAM-091 | User's account is disabled or permission/delegation revoked, then a protected operation is retried | Deny on next protected request |
| IAM-092 | User attempts a sensitive field read with only the ordinary module view key | Deny sensitive fields; return only permitted fields if partial response is supported |
| IAM-093 | A publish/approve operation is attempted before required workflow state/validation | Deny |
| IAM-094 | A row update changes ownership, committee, assignee, or relationship to an unauthorized scope | Deny |


## M. Account lifecycle access policy (approved)
| ID | Scenario | Expected |
|---|---|---|
| IAM-095 | Active account calls a protected module operation with the required permission and record/field scope | Allow |
| IAM-096 | Pending account attempts any ordinary protected module/API or profile read | Deny; only dedicated first-login password-change flow may be used |
| IAM-097 | Pending account completes the dedicated first-login password-change flow | Allow only the password-change operation; no other data access |
| IAM-098 | Pending account attempts to use password-change flow token/session to call an ordinary protected API | Deny |
| IAM-099 | Locked account attempts sign-in or a protected request using an existing token | Deny |
| IAM-100 | Disabled account attempts sign-in or a protected request using an existing token | Deny |
| IAM-101 | Archived account attempts sign-in or a protected request using an existing token | Deny |
| IAM-102 | Member attempts to change their own account status | Deny |
| IAM-103 | Authorized administrator changes an account status through the trusted flow | Allow only for explicitly authorized transitions; audit event recorded |


## N. Super Admin singleton policy (approved)
| ID | Scenario | Expected |
|---|---|---|
| IAM-104 | Any actor attempts to create a second Super Admin account | Deny |
| IAM-105 | System Admin or Deputy Admin attempts to assign or promote a user to Super Admin | Deny |
| IAM-106 | A user attempts to grant themselves the Super Admin role or equivalent global authority | Deny |
| IAM-107 | Ordinary role assignment or direct permission grant attempts to reproduce Super Admin authority | Deny |
| IAM-108 | Approved break-glass recovery is invoked for the sole Super Admin identity | Allow only through the separately approved and audited recovery procedure; no second standing Super Admin is created |


## O. No direct user permission grants in v1 (approved)
| ID | Scenario | Expected |
|---|---|---|
| IAM-109 | An administrator attempts to grant an individual permission directly to a user account in v1 | Deny; direct user grants are not supported |
| IAM-110 | An account has a row in the legacy/future user_permissions table but no role-derived authority | Deny; the row must not contribute to effective permissions in v1 |
| IAM-111 | An administrator delegates an operational permission within their own approved delegation ceiling | Allow only when the delegation workflow, scope, and audit requirements pass |
| IAM-112 | An administrator attempts to delegate a permission they do not hold or exceed their delegation ceiling | Deny |
| IAM-113 | A delegation attempts to confer Super Admin authority or bypass role boundaries | Deny |


## P. Session revocation freshness (approved: maximum 60 seconds)
| ID | Scenario | Expected |
|---|---|---|
| IAM-114 | An active session performs a protected request while account and permissions remain valid | Allow according to permissions and scope |
| IAM-115 | An account is disabled or locked while a session is active; the session makes a protected request | Deny within 60 seconds of the authoritative status change |
| IAM-116 | A user's role or delegation is revoked while a session is active | Revoked authority is no longer usable within 60 seconds |
| IAM-117 | A cached authorization decision is older than 60 seconds | Revalidate authoritative server-side state before allowing the request |
| IAM-118 | A sensitive operation is attempted using only a cached authorization decision | Require a fresh server-side authorization check |
| IAM-119 | A request presents a valid JWT whose provider session is revoked or absent from the active server-side session mapping | Deny |
| IAM-120 | A protected operation is attempted directly through the client Data API, bypassing the trusted gateway | Deny while the gateway-only architecture is in force |
| IAM-121 | A revocation event occurs and cache invalidation is available | Invalidate affected cached authorization/session decisions immediately; never exceed the 60-second ceiling |


## Planning & Projects — published plans and objectives visibility
| ID | Scenario | Expected |
|---|---|---|
| PP-001 | An authenticated Member reads a published annual, quarterly, or monthly plan within the committee | Allow read-only |
| PP-002 | An authenticated Member reads objectives belonging to a published plan | Allow read-only |
| PP-003 | A Member attempts to read a draft, in-review, archived, or otherwise unpublished plan/objective | Deny |
| PP-004 | A Member attempts to create, update, publish, approve, or archive a plan/objective | Deny |
| PP-005 | A Member reads internal KPI measurement values/history through the published-plan visibility path | Deny |
| PP-006 | A Member can read a published plan linked to a project but is not a project team member or task assignee, then attempts to read that project/task | Allow plan/objective read; deny project/task read unless a separate scope rule grants access |


## Planning & Projects — project team member visibility
| ID | Scenario | Expected |
|---|---|---|
| PP-007 | A Member has an active membership in a project team and reads the project profile, linked objectives, milestones, and progress updates | Allow read-only |
| PP-008 | An active project team Member reads deliverable metadata or content | Allow only when the linked document's own confidentiality and access rules permit |
| PP-009 | A project team Member attempts to administer the project or modify project-wide fields based only on team membership | Deny |
| PP-010 | A project team Member attempts to read another member's task assignment or private task updates | Deny unless separately assigned and explicitly authorized |
| PP-011 | A project team Member attempts to read a restricted document or sensitive evaluation | Deny unless a separate approved sensitive-access rule permits it |
| PP-012 | A Member attempts project access before membership start or after membership end/revocation | Deny |


## Planning & Projects — task assignee permissions
| ID | Scenario | Expected |
|---|---|---|
| PP-013 | A Member assigned to a task reads task details and permitted linked project context | Allow within task/project scope |
| PP-014 | An assignee updates their own assignment status through an allowed workflow transition | Allow; record actor and status history |
| PP-015 | An assignee adds an execution update/progress note to their own assignment | Allow; attribute to authenticated actor |
| PP-016 | An assignee submits a deliverable or records a delay reason/extension request | Allow; preserve submission/request history |
| PP-017 | An assignee attempts to reassign the task, edit another member's assignment, change the authoritative due date, delete the task, or finally close/approve it without explicit authority | Deny |
| PP-018 | A project team member who is not the assignee attempts to read the assignee's private assignment updates | Deny unless separately authorized |


## Q. Planning & Projects — table-level RLS and relationship isolation (PP-019 onward)

| ID | Scenario | Expected |
|---|---|---|
| PP-019 | A Member reads a published plan and published objectives but attempts to enumerate linked projects/tasks through their IDs or joins | Allow plan/objective safe fields; deny project/task rows unless a separate team/assignment scope exists |
| PP-020 | A Member reads a published objective whose parent plan is draft, archived, or unpublished | Deny objective row and prevent parent-state leakage |
| PP-021 | A Member reads an objective under a published plan but attempts to read KPI definitions or KPI measurements | Deny KPI rows and values/history |
| PP-022 | A Member reads KPI measurements by guessing an `objective_kpi_id` | Deny; no row-existence or value leakage |
| PP-023 | A Member is an active project-team member and reads project details, linked objectives, milestones, project updates, and deliverable metadata | Allow only non-sensitive workspace fields within active membership dates |
| PP-024 | A Member's project-team membership has not started, has ended, or has been revoked | Deny project workspace access; enforce revocation within 60 seconds |
| PP-025 | A project-team Member reads another member's task assignment, task updates, or assignment status history | Deny unless the requester independently has a valid assignment relationship and the specific field scope |
| PP-026 | A Member has a published-plan read relationship but no project-team membership or task assignment | Allow published plan/objective only; deny project, milestone, project update, task, and assignment |
| PP-027 | A Member is assigned to a task and reads task details plus safe linked project context | Allow within own active assignment; do not grant project administration or project-team membership |
| PP-028 | A task assignee attempts to read linked meeting minutes, attendance, training participants, or other linked-module records solely through a typed task link | Deny target records unless the target module independently authorizes the relationship |
| PP-029 | A Member attempts to update another member's assignment or submit an update against another `task_assignment_id` | Deny; no mutation and no row-existence leakage |
| PP-030 | An assignee updates their own assignment status through an allowed transition | Allow; server derives actor and appends assignment status history |
| PP-031 | An assignee attempts to change `member_id`, `task_id`, assignment due date, authoritative task due date, or reassign themselves | Deny |
| PP-032 | An assignee submits a progress update, deliverable reference, delay reason, or extension request for their own active assignment | Allow append-only; attribute actor/time server-side |
| PP-033 | An assignee edits/deletes a prior task update or history row | Deny; allow a new correction/follow-up entry through the workflow |
| PP-034 | An assignee submits an extension request and then attempts to use the request to change the authoritative due date | Deny due-date change until separately approved |
| PP-035 | A project-team Member attempts to insert a project-wide update or edit a project milestone based only on membership | Deny |
| PP-036 | A project-team Member reads a deliverable whose linked document is Confidential/Highly_Confidential or otherwise restricted | Deny document content/metadata fields not permitted by the document policy |
| PP-037 | A Member can read a project deliverable metadata row and then attempts to fetch the linked storage object/version directly | Deny unless document/version/storage authorization independently passes |
| PP-038 | A Deputy Admin creates or updates a normal Planning & Projects record within committee scope with the matching action permission | Allow; audit event and workflow validation required |
| PP-039 | A Deputy Admin attempts a Planning & Projects action without its exact granular permission or outside committee scope | Deny |
| PP-040 | A System Admin attempts a Planning & Projects operation without an exact active Super Admin delegation | Deny |
| PP-041 | A client attempts to forge `created_by`, `recorded_by`, `changed_by`, `member_id`, or another actor/ownership field | Reject or overwrite from trusted server context; no privilege escalation |
| PP-042 | A user attempts hard DELETE on any Planning & Projects table, including history/link rows | Deny; use approved archive/revoke/unlink workflow where available |
| PP-043 | A user changes a row's project/plan/objective/task relationship to move it into a scope they can access | Deny unless the actor has the exact relationship-management permission and the full workflow passes |
| PP-044 | A project-team membership or task assignment is revoked while the user has a cached authorization decision | Deny within 60 seconds; invalidate sooner when possible |
| PP-045 | A query joins a permitted parent row to a restricted child row or uses counts/existence filters to infer restricted records | Deny restricted child data and prevent side-channel leakage |


## R. Training Management — table-level RLS and workflow isolation (TM-001 onward)

| ID | Scenario | Expected |
|---|---|---|
| TM-001 | A Member queries a draft, archived, or audience-ineligible Training Program by guessed UUID | Deny; only published audience-eligible or own-enrolled program projection is visible |
| TM-002 | A Member attempts to create an enrollment directly or through a client API | Deny; no trainee self-registration |
| TM-003 | A Member queries another trainee's profile or contact data | Deny |
| TM-004 | A Member linked to a TRAINEES row reads their own safe trainee profile | Allow own safe fields only; no account credentials or unrelated member data |
| TM-005 | A client attempts to set another Member's `TRAINEES.member_id` or spoof the authenticated trainee identity | Deny/reject; identity relationship is server-derived |
| TM-006 | An external trainee is created or imported and attempts to obtain login access through the trainee record | Deny; no account is created by Training Management |
| TM-007 | A Member reads their own enrollment and attempts to enumerate other enrollments in the same program | Allow own enrollment only; deny other trainee rows |
| TM-008 | An operator creates a duplicate `(program_id, trainee_id)` enrollment | Reject unique conflict; no duplicate enrollment |
| TM-009 | An enrollment transition attempts to use a state outside the six approved states or an invalid transition | Deny; preserve the approved six-state workflow and no-waitlist rule |
| TM-010 | A Member attempts to change enrollment status, registration time, or program assignment | Deny |
| TM-011 | A Member reads a program's sessions without being enrolled or otherwise explicitly in scope | Deny sessions not independently visible under participation/assignment scope |
| TM-012 | A Member enrolled in a program reads its published session schedule | Allow safe schedule fields only |
| TM-013 | A trainer assigned to one session attempts to read another session or all program sessions | Allow only explicitly assigned session scope |
| TM-014 | An external trainer is linked to a program/session and attempts to authenticate using that trainer record | Deny; external trainer records do not create accounts |
| TM-015 | An internal trainer linked to a Member attempts to gain IAM privileges from `TRAINERS.member_id` | Deny; linkage alone grants no IAM role or account authority |
| TM-016 | A Member queries trainer qualifications/certifications and tries to fetch the linked confidential document directly | Allow only approved summary; deny document/version/storage unless Documents Management independently permits |
| TM-017 | A project-team member or task assignee attempts to access trainee records, enrollment, attendance, or evaluations through a task/program link | Deny unless an independent Training relationship exists |
| TM-018 | A Deputy Admin performs an authorized program/session/trainer/enrollment operation within committee scope | Allow with exact operational action, workflow validation, and audit |
| TM-019 | A Deputy Admin attempts a Training operation outside committee scope or without the required action permission | Deny |
| TM-020 | A System Admin attempts a Training operation without exact active Super Admin delegation | Deny |
| TM-021 | A bulk-import operator reads their permitted import batch and validation errors | Allow only to authorized import operators; audit access and protect personal data |
| TM-022 | A Member attempts to read `TRAINEE_IMPORT_BATCHES`, `TRAINEE_IMPORT_ROWS.raw_data`, or import error details | Deny |
| TM-023 | A bulk import attempts to create a duplicate trainee/enrollment or forge matched trainee identity | Reject duplicate/forged match; trusted validation and matching only |
| TM-024 | An assigned trainer attempts to edit or insert attendance for an assigned session | Deny; trainer attendance view is read-only unless a separately approved attendance-entry permission exists |
| TM-025 | An authorized attendance operator records initial attendance for a trainee enrolled in the session's program | Allow; validate enrollment/program relationship and unique session-trainee pair |
| TM-026 | A user records attendance for a trainee not enrolled in the session's program | Deny |
| TM-027 | Attendance metrics are calculated for Present, Late, Absent, and Excused | Present + Late count; Excused excluded; no status reinterpretation |
| TM-028 | A Deputy Admin or System Admin attempts to correct an already-saved attendance row | Deny |
| TM-029 | Super Admin corrects saved attendance without a reason or without an immutable before/after log | Deny; reason and correction log are mandatory |
| TM-030 | Super Admin corrects attendance through the trusted correction workflow with reason | Allow; preserve old/new status, actor, timestamp, and audit trail |
| TM-031 | A Member attempts to read another trainee's attendance or attendance correction log | Deny; own attendance only, correction log Super Admin only |
| TM-032 | A System Admin or Deputy Admin attempts to read or modify `ATTENDANCE_CORRECTION_LOG` as an audit record | Deny |
| TM-033 | A Member attempts to edit evaluation criteria or another trainee's evaluation | Deny |
| TM-034 | A Member linked to a trainee reads their own session/final evaluation safe result | Allow own identity-linked result only; keep session and final evaluation distinct |
| TM-035 | An assigned evaluator reads or submits an evaluation not assigned to them | Deny |
| TM-036 | A Member attempts to read private evaluator notes or another trainee's scores | Deny |
| TM-037 | A Deputy Admin reads operational evaluation results but is not the assigned evaluator and lacks the separate sensitive-note permission | Allow permitted operational fields only; deny private evaluator notes |
| TM-038 | A client forges `evaluator`, `recorded_by`, `uploaded_by`, `created_by`, or correction actor fields | Reject or overwrite from trusted server identity; no privilege escalation |
| TM-039 | A user accesses session/program survey responses only because they can view the Training Program or Session | Deny unless Surveys Management independently authorizes the response |
| TM-040 | A query joins an allowed program/session to restricted trainees, import rows, attendance, or evaluation rows and infers restricted data through counts/existence | Deny restricted child data and prevent side-channel leakage |
| TM-041 | A user attempts hard DELETE on any Training Management table or historical correction/evaluation record | Deny; use archive, cancellation, revocation, or audited invalidation |
| TM-042 | A program's capacity or registration window is exceeded during concurrent enrollment attempts | Trusted transactional validation rejects excess enrollment; RLS alone is not considered sufficient |
| TM-043 | A trainer's program assignment is revoked while the trainer has a cached authorization decision | Deny on the next protected request under the approved freshness contract; invalidate sooner when possible |
| TM-044 | A trainee's enrollment is cancelled/withdrawn and they attempt to access future sessions or attendance through stale cached scope | Deny future participation scope according to approved enrollment workflow |
| TM-045 | A Member attempts to use program visibility to access trainer private contact details, import files, or linked restricted documents | Deny fields/files not independently permitted |

## S. Evaluation & Performance Management — table-level RLS and workflow isolation (EPM-001 onward)

| ID | Scenario | Expected |
|---|---|---|
| EPM-001 | Member queries another Member's monthly evaluation by guessed UUID | Deny; no row/existence leakage |
| EPM-002 | Member queries own draft/unapproved evaluation | Deny; only released approved safe projection |
| EPM-003 | Member reads own approved evaluation | Allow safe result only; no private evaluator comments |
| EPM-004 | Member creates or submits self-evaluation | Deny |
| EPM-005 | Member scores, edits, approves, reopens, or comments on own evaluation | Deny |
| EPM-006 | Member joins another Member's evaluation scores/notes | Deny; no child leakage |
| EPM-007 | Evaluator accesses evaluation without explicit assignment/authority | Deny |
| EPM-008 | Deputy Admin accesses sensitive member evaluations using broad role only | Deny absent explicit sensitive-workflow delegation |
| EPM-009 | System Admin accesses member evaluations without exact active delegation | Deny |
| EPM-010 | Authorized Committee Chair evaluates Member for monthly period | Allow with server actor/time and workflow validation |
| EPM-011 | Duplicate evaluation for same Member and period | Reject unique conflict |
| EPM-012 | Evaluation score outside 1–10 | Reject |
| EPM-013 | Completed evaluation weights total other than 100% | Reject finalization |
| EPM-014 | Criterion/weight changed after completed evaluation | Historical snapshots and weighted result unchanged |
| EPM-015 | Hard delete member evaluation or score | Deny; audited correction/void only |
| EPM-016 | Reopen evaluation without dedicated permission or reason | Deny |
| EPM-017 | Authorized reopen with reason and prior/new versions | Allow; immutable history and AUDIT_LOG event |
| EPM-018 | Client forges evaluator, approver, actor, or timestamp | Reject/overwrite from trusted server |
| EPM-019 | Member accesses criteria management rows | Deny; safe explanatory projection only |
| EPM-020 | Deputy changes criteria without explicit permission | Deny |
| EPM-021 | Member creates/changes evaluation period | Deny |
| EPM-022 | Duplicate monthly period for same year/month | Reject unique conflict |
| EPM-023 | Member infers others' evaluations via counts/filters/aggregates | Deny restricted aggregate and side channel |
| EPM-024 | Project team Member accesses project evaluation through membership | Deny |
| EPM-025 | Task assignee accesses project evaluation through task link | Deny |
| EPM-026 | Assigned authorized evaluator reads/submits project evaluation | Allow assigned scope only |
| EPM-027 | System Admin accesses project/program evaluations without exact delegation | Deny |
| EPM-028 | Deputy accesses project/program evaluations through broad role only | Deny absent explicit assignment/delegation |
| EPM-029 | Trainee/trainer/enrolled Member accesses program evaluation through Training links | Deny absent independent evaluator authorization |
| EPM-030 | Hard delete project/program evaluation | Deny; audited void/archive only |
| EPM-031 | Member reads committee KPI definitions | Allow published/approved definitions only |
| EPM-032 | Member reads unpublished KPI measurements or raw evidence | Deny; published aggregate only |
| EPM-033 | Deputy records KPI measurement with committee scope and explicit permission | Allow; server recorder/time and target snapshot |
| EPM-034 | Client overwrites prior KPI value/source/recorder without correction workflow | Deny; append correction history |
| EPM-035 | Indicator definition/target edit changes historical KPI meaning | Preserve historical snapshots |
| EPM-036 | Member reads draft committee performance review | Deny |
| EPM-037 | Member reads approved/published committee review | Allow published fields only |
| EPM-038 | Preparer approves own review without separate authority | Deny |
| EPM-039 | Hard delete committee review | Deny; archive/void with audit |
| EPM-040 | Impact plan links to a project only, a program only, or both through typed link tables | Allow all three valid combinations; reject a plan with no project/program link |
| EPM-041 | Member accesses impact plan not published or assigned | Deny; no scope inherited from related project/program |
| EPM-042 | Child impact record uses unrelated/forged parent relationship | Deny; validate actual parent |
| EPM-043 | Member fetches confidential evidence document linked to impact measurement | Deny unless Documents Management independently authorizes |
| EPM-044 | Client forges impact measurement recorder/time | Reject/overwrite from trusted server |
| EPM-045 | Assigned impact follow-up owner submits own progress | Allow own assigned follow-up only |
| EPM-046 | Follow-up owner edits another owner's follow-up or reassigns self | Deny |
| EPM-047 | User overwrites/deletes historical impact measurement | Deny; append-only correction |
| EPM-048 | Member reads draft annual review | Deny |
| EPM-049 | Member reads approved annual summary | Allow published summary only; deny private monthly evaluations |
| EPM-050 | Annual review omits analytical achievements/challenges/plan achievement and is only an average | Reject incomplete annual workflow |
| EPM-051 | Recommendation assignee reads source evaluation through source link | Deny absent independent source authorization |
| EPM-052 | Assigned Member reads own recommendation and safe linked task context | Allow own recommendation; task policy independently applies |
| EPM-053 | Recommendation assignee changes source/owner/due date, reassigns, or closes | Deny absent separate workflow authority |
| EPM-054 | Client forges recommendation source_type/source_id pair | Deny unless approved typed-reference validation passes |
| EPM-055 | System Admin/Deputy reads AUDIT_LOG based only on evaluation operations role | Deny absent separate audit permission |
| EPM-056 | Query joins visible recommendation/impact plan to restricted evaluations/evidence/comments | Deny restricted child/source data and side channels |
| EPM-057 | Member hard-deletes any Evaluation & Performance record/history | Deny; archive/cancel/void/append-only correction |
| EPM-058 | Evaluator assignment/delegation revoked while cached authorization exists | Deny next protected request under freshness contract; invalidate sooner where possible |

| EPM-059 | Impact plan is linked to both a project and a program using typed junction rows | Allow both links; verify real FKs and independent parent authorization |
| EPM-060 | Impact plan has no project or program link after transaction completion | Reject; each plan must have at least one typed parent link |
| EPM-061 | Member guesses an IMPACT_PLAN_PROJECT_LINKS or IMPACT_PLAN_PROGRAM_LINKS row for an unpublished/unassigned plan | Deny; no link-row existence leakage |
| EPM-062 | Deputy creates an impact-plan link without impact-plan management permission or outside committee scope | Deny |
| EPM-063 | User follows a valid impact-plan link to read project/program internals or evaluation rows | Deny unless target module independently authorizes the requested record |


### EPM — baseline and follow-up physical-design acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-064 | Create a baseline measurement whose indicator belongs to a different impact plan | Reject; plan/indicator relationship must match |
| EPM-065 | Insert a second current baseline for the same plan and indicator | Reject; unique (plan_id, indicator_id) |
| EPM-066 | Insert a negative baseline sample_size | Reject; NULL or non-negative integer only |
| EPM-067 | Member attempts to read an impact baseline row without an explicitly approved safe projection/permission | Deny; no baseline/evidence leakage |
| EPM-068 | Create multiple follow-up occurrences for one impact plan | Allow as independent IMPACT_FOLLOW_UPS rows; no JSON schedule storage or one-row-per-plan restriction |
| EPM-069 | A Member is named as follow-up owner but lacks the required EPM permission/record scope | Deny; owner designation alone grants no access |


### EPM — Impact Measurement Plan lifecycle acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-070 | Create an impact plan directly in any state other than Draft through an untrusted client write | Reject; initial state is server-controlled |
| EPM-071 | Submit a Draft impact plan for review | Allow only with exact plan-submit permission and valid committee scope; append actor/time history |
| EPM-072 | Transition Under_Review back to Draft without a return reason | Reject |
| EPM-073 | Approve an Under_Review plan without exact approval authority | Deny |
| EPM-074 | Attempt a transition not in the approved transition graph | Reject |
| EPM-075 | Move an Active plan to On_Hold without a reason | Reject |
| EPM-076 | Resume an On_Hold plan to Active with required authority | Allow; append actor/time history |
| EPM-077 | Cancel an Approved, Active, or On_Hold plan without a reason | Reject |
| EPM-078 | Complete an Active plan with required authority and valid completion checks | Allow; preserve related history |
| EPM-079 | Directly reopen a Completed or Cancelled plan | Reject; only transition to Archived is permitted |
| EPM-080 | Archive a Completed or Cancelled plan | Allow only with archive authority; preserve all related rows/history |
| EPM-081 | Member or named plan owner attempts to change plan status based only on ownership | Deny; ownership alone grants no access |
| EPM-082 | System Admin attempts a plan lifecycle action without exact active Super Admin delegation | Deny |
| EPM-083 | Client attempts to forge status actor, timestamp, or status-history rows | Reject/overwrite from trusted server; history is append-only |
| EPM-084 | User attempts hard DELETE of a plan or its lifecycle history | Deny; archival only |
| EPM-085 | Query infers an unpublished plan through status history, baseline, follow-up, or typed project/program link rows | Deny restricted child/link/history data and side-channel leakage |


### EPM — Impact Follow-up lifecycle acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-086 | Create a follow-up occurrence in a client-supplied lifecycle state | Reject client-controlled initial state; trusted workflow initializes Scheduled |
| EPM-087 | Start a Scheduled follow-up with exact action permission and scope | Allow transition to In_Progress; append server actor/time history |
| EPM-088 | Cancel a Scheduled or In_Progress follow-up without a reason | Reject |
| EPM-089 | Complete an In_Progress follow-up without required findings/completion data | Reject |
| EPM-090 | Attempt an invalid transition from Scheduled or In_Progress | Reject |
| EPM-091 | Follow-up planned_at is in the past and persisted state is Scheduled or In_Progress | Display derived Overdue; do not write Overdue into the persisted status |
| EPM-092 | Client attempts to set or clear Overdue directly | Reject |
| EPM-093 | Complete or cancel an overdue follow-up through the authorized workflow | Allow valid transition to Completed or Cancelled; append actor/time history |
| EPM-094 | Directly reopen a Completed or Cancelled follow-up | Reject; terminal states remain terminal |
| EPM-095 | Named follow-up owner reads or mutates the record without independent authorized scope | Deny; owner designation alone grants no access |
| EPM-096 | Assigned owner submits permitted progress for their own active follow-up | Allow only the approved fields/action; server derives actor/time |
| EPM-097 | System Admin attempts follow-up lifecycle action without exact active Super Admin delegation | Deny |
| EPM-098 | Client forges follow-up actor, timestamp, or lifecycle history | Reject/overwrite from trusted server; history is append-only |
| EPM-099 | User attempts hard DELETE of follow-up or its history | Deny; retain history |
| EPM-100 | User accesses follow-up only through parent plan/project/program visibility | Deny unless follow-up-specific relationship/permission independently passes |


### EPM — Impact Measurement lifecycle acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-101 | Create a measurement with a client-forged lifecycle state or actor | Reject; trusted workflow assigns initial state/actor |
| EPM-102 | Submit a valid Draft measurement | Allow Draft -> Submitted; append actor/time history |
| EPM-103 | Reviewer requests correction without a reason/instructions | Reject |
| EPM-104 | Return Submitted measurement for correction | Allow Submitted -> Needs_Correction with reviewer reason/instructions |
| EPM-105 | Resubmit a corrected measurement | Allow Needs_Correction -> Submitted; retain prior review history |
| EPM-106 | Recorder/submitter attempts to verify their own measurement | Deny, even if they otherwise hold review permission |
| EPM-107 | Authorized independent reviewer verifies a valid Submitted measurement | Allow Submitted -> Verified; append actor/time history |
| EPM-108 | Reject a Submitted measurement without a reason | Reject |
| EPM-109 | Authorized independent reviewer rejects a Submitted measurement with reason | Allow Submitted -> Rejected; preserve history |
| EPM-110 | Attempt to reopen or resubmit a Rejected measurement | Deny; require a new measurement record |
| EPM-111 | Include Draft/Submitted/Needs_Correction/Rejected/Superseded measurement in confirmed impact totals | Exclude; only Verified values count |
| EPM-112 | Edit/overwrite a Verified measurement in place | Deny; require a linked replacement record |
| EPM-113 | Supersede a Verified measurement before its replacement is Verified | Deny; prior verified value remains current |
| EPM-114 | Verify a linked replacement measurement and supersede the prior Verified record | Allow through trusted atomic workflow; preserve both records and link/history |
| EPM-115 | Client attempts to forge verification actor/time, status history, or supersession link | Reject/overwrite from trusted server; history is append-only |
| EPM-116 | Access measurement/evidence solely through indicator or document linkage without independent scope | Deny |
| EPM-117 | User attempts hard DELETE of measurement or review history | Deny; retain history |
| EPM-118 | System Admin attempts measurement review without exact active Super Admin delegation | Deny |


### EPM — consolidated remaining lifecycle acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-119 | Create a member evaluation period directly as Open/Closed/Archived from an untrusted client | Reject; trusted workflow initializes Scheduled |
| EPM-120 | Open a Scheduled period with valid dates/deadline and exact permission | Allow Scheduled -> Open; append actor/time history |
| EPM-121 | Close an Open period with exact permission and close checks | Allow Open -> Closed; preserve period/evaluation history |
| EPM-122 | Cancel a Scheduled period or archive a Closed/Cancelled period | Allow only the defined transition with exact permission; no hard delete |
| EPM-123 | Attempt to reopen a Closed/Cancelled period | Reject; late correction uses member-evaluation reopen workflow |
| EPM-124 | Transition a member evaluation Open -> In_Progress -> Closed with authorized Administration/Chair | Allow; append immutable actor/time history |
| EPM-125 | Reopen a Closed member evaluation without dedicated permission/reason | Reject |
| EPM-126 | Reopen a Closed member evaluation with exact permission, reason, and prior-version snapshot | Allow Closed -> Reopened; preserve old/new versions |
| EPM-127 | Member attempts self-evaluation, evaluator-comment mutation, or access to another member's evaluation | Deny |
| EPM-128 | Change MEMBER_EVALUATION_CRITERIA definition/weight | Apply prospectively only; historical snapshots remain unchanged |
| EPM-129 | Member or unauthorized operator activates/deactivates evaluation criteria | Deny; no separate criteria status column |
| EPM-130 | Close an evaluation with applied weights not totaling exactly 100% | Reject |
| EPM-131 | Mutate scores/weights after parent evaluation is Closed without authorized reopen | Reject |
| EPM-132 | Create a committee KPI indicator directly as Active from an untrusted client | Reject; initialize Draft |
| EPM-133 | Activate a complete committee KPI indicator with exact permission | Allow Draft -> Active |
| EPM-134 | Deactivate an Active committee KPI indicator | Allow Active -> Inactive; historical measurements remain readable to authorized roles |
| EPM-135 | Reactivate an Inactive KPI indicator or archive it | Allow only the defined transition; Archived is terminal |
| EPM-136 | Change KPI definition/unit/target after measurements exist without a new version | Reject; prevent historical reinterpretation |
| EPM-137 | Submit a Draft committee KPI measurement | Allow Draft -> Submitted; append actor/time |
| EPM-138 | Recorder/submitter attempts to verify their own KPI measurement | Deny |
| EPM-139 | Verify an eligible KPI measurement with an independent authorized reviewer | Allow Submitted -> Verified |
| EPM-140 | Include non-Verified or Superseded KPI measurement in confirmed KPI reporting | Exclude; only current Verified measurement counts |
| EPM-141 | Correct a Verified KPI measurement in place or supersede it before replacement verification | Reject; require linked replacement and atomic verified swap |
| EPM-142 | Submit a Draft committee performance review | Allow Draft -> Submitted with preparer attribution |
| EPM-143 | Preparer attempts self-approval of committee performance review | Deny by default |
| EPM-144 | Return a Submitted committee review without reason/instructions | Reject |
| EPM-145 | Approve a Submitted committee review with exact independent approval authority | Allow Submitted -> Approved |
| EPM-146 | Expose an Approved but unpublished committee review to Members | Deny; publication is a separate permission |
| EPM-147 | Project team member/task assignee attempts to read or approve PROJECT_EVALUATIONS without evaluation permission | Deny |
| EPM-148 | Submit a Draft project evaluation with authorized evaluator | Allow Draft -> Submitted |
| EPM-149 | Evaluator attempts self-approval of project evaluation | Deny by default |
| EPM-150 | Correct an Approved project evaluation by overwriting it or supersede before replacement approval | Reject; require linked replacement and approval first |
| EPM-151 | Reject a Submitted project evaluation with reason, then attempt to reopen it | Allow rejection; deny reopening; require a new record |
| EPM-152 | Trainee, trainer, attendee, or survey participant attempts to access PROGRAM_EVALUATIONS based only on that relationship | Deny |
| EPM-153 | Submit a Draft program evaluation with authorized evaluator | Allow Draft -> Submitted |
| EPM-154 | Evaluator attempts self-approval of program evaluation | Deny by default |
| EPM-155 | Correct an Approved program evaluation in place | Reject; require linked replacement and preserve old version |
| EPM-156 | Include a Rejected/Superseded program evaluation as current confirmed result | Exclude |
| EPM-157 | Activate an Impact Indicator while its parent plan is Draft/Under_Review/Cancelled/Archived | Reject |
| EPM-158 | Activate an eligible complete Impact Indicator under an Approved/Active plan | Allow Draft -> Active with exact permission |
| EPM-159 | Deactivate an Active Impact Indicator | Allow Active -> Inactive; preserve baselines and measurements |
| EPM-160 | Change an indicator unit/meaning after baseline or measurements exist without versioned workflow | Reject; no silent reinterpretation |
| EPM-161 | Reactivate or archive an Inactive Impact Indicator | Allow only the defined transition; Archived is terminal |
| EPM-162 | Create an Annual Performance Review without an assigned preparer or valid year scope | Reject |
| EPM-163 | Move an Annual Review Draft -> In_Progress -> Submitted with authorized preparation | Allow; retain preparer and timestamp |
| EPM-164 | Return a Submitted Annual Review for correction without reviewer reason | Reject |
| EPM-165 | Preparer attempts to approve their own Annual Review | Deny by default |
| EPM-166 | Publish an Annual Review without separate publication authority | Deny |
| EPM-167 | Member requests unpublished Annual Review or underlying private monthly evaluations | Deny; published safe summary only |
| EPM-168 | Publish an approved Annual Review through the separate authorized workflow | Allow Approved -> Published; expose only safe summary projection |
| EPM-169 | Create/open a recommendation and assign a Member without exact operational permission | Deny |
| EPM-170 | Assigned Member changes recommendation source, assignee, due date, or closes/cancels it | Deny; allow only permitted own-progress submission |
| EPM-171 | Recommendation due date passes while persisted state is nonterminal | Display derived Overdue; do not persist or accept client-supplied Overdue |
| EPM-172 | Recommendation status is changed because linked task status changed, or vice versa | Reject implicit synchronization; each workflow transitions independently |


### EPM — Immutable History & Versioning acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-173 | Insert history/version row with no typed subject FK or more than one typed subject FK | Reject via exactly-one typed-subject constraint |
| EPM-174 | Insert history/version row with a typed subject ID that does not exist | Reject via real FK; no polymorphic fallback |
| EPM-175 | Client attempts direct INSERT into history/version/correction/detail tables | Deny; only trusted workflow writer may append |
| EPM-176 | Client or ordinary admin attempts UPDATE/DELETE of immutable history/version/detail row | Deny; append compensating event/new version instead |
| EPM-177 | Trusted workflow appends status-change event without authenticated actor or server timestamp | Reject |
| EPM-178 | Client forges actor_user_account_id, occurred_at, version number, or content hash | Ignore/reject client values; trusted writer derives them |
| EPM-179 | Append history event with an invalid event_type | Reject via allowlist |
| EPM-180 | History event requires a reason under the source workflow but reason is missing | Reject |
| EPM-181 | Store password, access token, session token, or secret in snapshot/change_summary | Reject/redact before persistence |
| EPM-182 | Create a material snapshot with missing/unsupported snapshot_schema_version | Reject |
| EPM-183 | Create two snapshots with same version_chain_id and version_number | Reject via unique constraint |
| EPM-184 | Snapshot typed parent row has a different version_chain_id | Reject |
| EPM-185 | Snapshot hash is client-supplied or fails deterministic server-side recomputation | Reject |
| EPM-186 | Attempt to update/delete a snapshot after creation | Deny |
| EPM-187 | Create correction link where prior and replacement versions are identical | Reject |
| EPM-188 | Link versions from different version chains or different typed record families | Reject in trusted validation |
| EPM-189 | Create two prior-version links for the same replacement version | Reject |
| EPM-190 | Create correction link with replacement version number not greater than prior | Reject |
| EPM-191 | Apply correction link without both applied_at and applied_by, or with only one populated | Reject |
| EPM-192 | Replacement measurement/evaluation is rejected | Keep prior verified/approved record current; correction link remains unapplied |
| EPM-193 | Verify/approve replacement and supersede prior record in separate transactions | Reject design path; apply atomically in one transaction |
| EPM-194 | Two concurrent replacements attempt to become current in the same chain | Serialize; only one replacement may become current |
| EPM-195 | Create member-evaluation detail row referencing a non-member-evaluation version | Reject |
| EPM-196 | Complete member-evaluation version has criterion weights not totaling 100.00 | Reject at transaction boundary |
| EPM-197 | Reopen a closed member evaluation | Create new version/detail set; retain prior immutable version |
| EPM-198 | Member attempts to read evaluator comments or restricted evaluation history through version tables | Deny; expose only approved/released safe projection |
| EPM-199 | User guesses another committee's version/history ID | Deny; exact source-record scope still applies |
| EPM-200 | User accesses correction link without access to both linked source records | Deny or return only a non-disclosing authorization-safe result |
| EPM-201 | Trusted workflow changes a business status but omits required history event | Transaction fails/rolls back |
| EPM-202 | Snapshot is created but business-row transition fails | Transaction rolls back snapshot, history, and correction link |
| EPM-203 | Correction changes a verified measurement's value in place instead of creating replacement record | Deny |
| EPM-204 | Schema evolves and an old snapshot is read without its original schema version/decoder | Reject unsafe reinterpretation; use version-aware decoder |
| EPM-205 | Authorized correction of an erroneous history fact is requested | Append a compensating event referencing the original; do not mutate/delete original |
| EPM-206 | User attempts to infer hidden source data from event metadata/change_summary | Deny sensitive fields; only allowlisted metadata visible |
| EPM-207 | Source record is archived and history is requested by an unauthorized role | Deny; archive does not broaden historical access |


### EPM — PERFORMANCE_RECOMMENDATIONS typed-source acceptance cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-208 | Create recommendation with no source FK | Reject: exactly one approved typed source is required |
| EPM-209 | Create recommendation with two or more source FKs populated | Reject via exactly-one-source CHECK |
| EPM-210 | Create recommendation with a source ID that does not exist | Reject via real FK; no polymorphic fallback |
| EPM-211 | Create recommendation from a Member Performance Evaluation not in Closed state | Reject |
| EPM-212 | Create recommendation from a Committee Performance Review not in Approved state | Reject |
| EPM-213 | Create recommendation from a Project Evaluation not in Approved state | Reject |
| EPM-214 | Create recommendation from a Program Evaluation not in Approved state | Reject |
| EPM-215 | Create recommendation from an Annual Performance Review in Draft, In_Progress, Submitted, or Needs_Correction | Reject |
| EPM-216 | Create recommendation from an Annual Performance Review in Approved or Published state | Allow only if actor also has exact source-use and recommendation-create permissions |
| EPM-217 | Create recommendation from a source in another committee scope | Deny |
| EPM-218 | Actor has recommendation-create permission but lacks permission to access/use restricted source | Deny without disclosing source contents |
| EPM-219 | User reads recommendation linked to a restricted member evaluation | Do not expose private comments, scores, evidence, or hidden source details |
| EPM-220 | User attempts to change source FK after recommendation creation | Deny; cancel with reason and create a new correctly linked recommendation |
| EPM-221 | Multiple recommendations reference the same eligible source | Allow; no uniqueness restriction on source FK |
| EPM-222 | Recommendation has linked_task_id and source FK | Treat them as independent typed relationships |
| EPM-223 | User can access linked task but lacks recommendation permission | Deny recommendation access |
| EPM-224 | Source is archived after recommendation creation | Preserve source link; re-evaluate access independently; do not delete or retarget recommendation |
| EPM-225 | Client submits a forged source kind/source ID pair or bypasses trusted source-state validation | Reject; source is resolved from exactly one typed FK and validated server-side |


### EPM — cross-module typed FK and authorization cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-226 | Create Project Evaluation with a nonexistent project_id | Reject through real FK; no polymorphic fallback |
| EPM-227 | Link Impact Plan to a project outside the plan's committee scope | Deny; FK existence does not override scope |
| EPM-228 | Create Program Evaluation with a nonexistent program_id | Reject through real FK |
| EPM-229 | Link Impact Plan to a program outside the plan's committee scope | Deny |
| EPM-230 | Attach evidence_document_id referencing a nonexistent DOCUMENTS.id | Reject through real FK |
| EPM-231 | User can access an impact measurement but lacks permission to view its evidence document | Deny document access; do not expose storage_key, filename, or sensitive metadata |
| EPM-232 | Create recommendation with linked_task_id referencing a nonexistent TASKS.id | Reject through real FK |
| EPM-233 | User can access linked task but lacks recommendation/source permission | Deny recommendation and source access |
| EPM-234 | Attempt to delete a project, program, document, or task referenced by historical EPM records | Reject through ON DELETE RESTRICT; use authorized archival instead |
| EPM-235 | Parent module migration has not created the referenced target table/key before EPM migration | Migration dependency check fails; do not apply EPM migration out of order |
| EPM-236 | User attempts to infer EPM authorization from project team, training participation, or document linkage alone | Deny unless exact EPM and source/document permissions independently allow it |


### EPM — deferred minimum-one Impact Plan link cases

| ID | Scenario | Expected result |
|---|---|---|
| EPM-237 | Insert an impact plan and its first project link in the same transaction | Commit succeeds |
| EPM-238 | Insert an impact plan and its first program link in the same transaction | Commit succeeds |
| EPM-239 | Insert an impact plan with both project and program links | Commit succeeds |
| EPM-240 | Commit a newly inserted impact plan with no project/program link | Deferred constraint rejects commit and rolls back |
| EPM-241 | Delete one of multiple links while at least one valid link remains | Commit succeeds |
| EPM-242 | Delete the final project/program link from a persisted plan | Deferred constraint rejects commit and rolls back |
| EPM-243 | Reassign a link from one plan to another | Validate both old and new plan IDs at commit; reject if either existing plan becomes linkless |
| EPM-244 | Link a project or program from a different committee scope | Reject even when the FK exists |
| EPM-245 | Create plan and link in either order within one transaction | Commit succeeds when at least one valid link exists at commit |
| EPM-246 | Trigger validation fails at commit | Entire transaction is rolled back; no partial plan/link state remains |
| EPM-247 | Two concurrent transactions attempt to remove different remaining links from the same plan | Serialize per plan; at most one may commit if the other would leave zero links |
| EPM-248 | Client attempts to call internal trigger validation helper directly | Deny; helper is not client-executable |
| EPM-249 | Client attempts to bypass deferred enforcement through direct link-table writes | Constraint still fires; invalid transaction cannot commit |
| EPM-250 | Remove one link while another link exists but the actor lacks permission to mutate that relationship | Deny under RLS/workflow authorization |


### EPM — actor/account versus Member identity acceptance cases (approved design; execution pending)

| ID | Scenario | Expected result |
|---|---|---|
| EPM-251 | Human evaluator actor references a valid user_accounts.id | Allow; actor FK targets user_accounts |
| EPM-252 | Evaluator actor column is populated with a members.id that has no matching user_accounts.id | Reject; no account/member ID fallback |
| EPM-253 | Evaluated member_id references a valid members.id | Allow; subject FK targets members |
| EPM-254 | Owner/assignee member field references a user_accounts.id that is not a members.id | Reject |
| EPM-255 | Actor account is linked to a Member through user_accounts.member_id | Keep actor identity as account ID and subject/owner identity as Member ID |
| EPM-256 | Client attempts to submit or alter evaluator/approver/created_by actor identity | Ignore/reject client value; derive actor server-side |
| EPM-257 | Historical EPM actor or Member is disabled/archived | Preserve FK and history; access follows current status and permissions |
| EPM-258 | Delete a referenced account or Member | Reject through ON DELETE RESTRICT |
| EPM-259 | User-kind history event has NULL actor_user_id | Reject |
| EPM-260 | System/Service-kind history event has NULL actor_user_id | Allow only if autonomous event kind is explicitly permitted and trusted |
| EPM-261 | System/Service-kind event supplies a human actor_user_id | Reject inconsistent actor_kind/account combination |
| EPM-262 | Client attempts to forge actor_kind or call an autonomous event path | Deny; trusted workflow controls actor classification |
