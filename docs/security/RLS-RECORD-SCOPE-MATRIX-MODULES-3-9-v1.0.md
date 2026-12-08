# TR Hub — RLS Record-Scope Matrix for Modules 3–9 v1.0

**Prepared:** 2026-12-08  
**Scope:** Qalyubia Training & Development Committee  
**Status:** Design matrix only. No SQL policies/grants deployed.  
**Depends on:** Permission Catalog v1.0, Authorization Architecture v1.0, source-reconciled physical dictionaries.

## 1. Role and action baseline

| Actor | Default module scope |
|---|---|
| Super Admin (SA) | Global application authority, including sensitive records, audit, export, and security administration. |
| System Admin (SY) | Exact technical/admin operations explicitly delegated by Super Admin. No blanket operational scope, audit, export, session revocation, or Super Admin lifecycle. |
| Deputy Admin (DA) | Broad operational authority across modules 2–9 inside committee scope: create, view, update, publish, approve, archive, subject to workflow and sensitivity exclusions. |
| Member (M) | Own, assigned, participating, attendee, trainer, or explicitly shared scope only, plus the previously approved published-plan/objective read exception. |
| External trainee (ET) | No system account or general application access. Only a narrowly scoped public/authorized survey intake path when invited. |
| Public visitor (PV) | No internal module access. Published public survey intake only through isolated endpoint/view. |

Rules:
- A role/action permission never bypasses record scope, field sensitivity, workflow, committee boundary, or account lifecycle.
- Foreign keys, channel membership, training enrollment, attendance, trainer assignment, document linkage, or survey recipient status do not independently grant access to unrelated records.
- Hard DELETE denied for all ordinary roles; use archive/revoke/correct workflows.
- All actor/user IDs are derived from trusted session context; never from request-body values.
- Export remains SA-only per the approved role decision, regardless of Deputy Admin's broad operational authority.

## 2. Module 3 — Training Management

| Table family | SA | SY | DA | Member | External trainee / public |
|---|---|---|---|---|---|
| TRAINING_PROGRAMS | All committee records | Exact delegated | Full operational scope | Published programs matching allowed audience; no drafts | No direct table access |
| TRAINERS and trainer profile children | All | Exact delegated | Manage/view operational trainer records | Limited display for programs/sessions they participate in; no private contact/qualification metadata unless explicitly shared | No direct table access |
| PROGRAM_TRAINERS / SESSION_TRAINERS | All | Exact delegated | Manage assignments | Read trainer display for own enrolled/participating session; no management | No direct table access |
| TRAINING_SESSIONS | All | Exact delegated | Full operational scope | Read published sessions available to their audience or own enrollment | No direct table access |
| TRAINEES | All incl sensitive | Exact delegated member-data operations only | Operational trainee administration, excluding separately restricted sensitive fields | A member-linked trainee may read only their own safe trainee profile | No general access |
| ENROLLMENTS | All | Exact delegated | Full operational scope | Own enrollment status only | Own enrollment status only through a dedicated token-bound endpoint if required |
| TRAINEE_IMPORT_BATCHES / ROWS | All | Exact delegated technical/import action | Manage operational import | Deny | Deny |
| ATTENDANCE | All | Exact delegated | Record/view attendance in committee scope | Own attendance only where released | Own attendance only via safe endpoint if explicitly required |
| ATTENDANCE_CORRECTION_LOG | All | Exact delegated only if separately approved; correction execution SA-only | Deny correction and private correction log | Deny | Deny |
| PERFORMANCE_EVALUATION_CRITERIA | All | Exact delegated | Manage criteria | No internal configuration access | Deny |
| TRAINEE_PERFORMANCE_EVALUATIONS / SCORES | All incl restricted notes | Exact delegated sensitive permission only | Operational access only to results needed for program administration; private evaluator notes and restricted details require separate permission | Own released result only; no evaluator-private notes | Own released result only through safe endpoint if explicitly approved |

Training-specific rules:
- Enrollment and attendance are different records. Attendance SELECT/INSERT must prove same-program enrollment and session/trainee match.
- External trainees do not receive user_accounts or Supabase Auth identities.
- A member-linked trainee is still not automatically authorized to see all trainee fields.
- Attendance correction is SA-only, reason-required, and append-only logged with old/new status, actor, and time.
- Evaluation participation does not grant access to private evaluator notes or other trainees' results.
- Member's access to their own training records does not imply access to internal training administration or import data.

## 3. Module 4 — Evaluation & Performance Management

| Table family | SA | SY | DA | Member | Public |
|---|---|---|---|---|---|
| MEMBER_EVALUATION_CRITERIA / PERIODS | All | Exact delegated technical configuration | Manage within approved evaluation workflow | Deny | Deny |
| MEMBER_PERFORMANCE_EVALUATIONS | All | Exact delegated only; no blanket sensitive access | Manage/review/approve per approved workflow; no unrestricted private notes by default | Own safe released result only | Deny |
| MEMBER_EVALUATION_SCORES / WEIGHTS | All | Exact delegated only | Authorized evaluators/approvers only; snapshot immutable after closure | Own released summary only; no raw evaluator notes/weight internals unless published | Deny |
| COMMITTEE_PERFORMANCE_INDICATORS / KPI_MEASUREMENTS | All | Exact delegated | Operational committee KPI management and verification | Deny internal KPI values under published-plan exception | Deny |
| COMMITTEE_PERFORMANCE_REVIEWS | All | Exact delegated | Prepare/review/approve according to separation-of-duties workflow | Published safe summary only if explicitly released | Deny |
| PROJECT_EVALUATIONS / PROGRAM_EVALUATIONS | All | Exact delegated | Authorized evaluation workflow; sensitive evaluation details remain separately permissioned | Own safe result only if the evaluation subject is a Member and publication is explicitly allowed | Deny |
| IMPACT_MEASUREMENT_PLANS / INDICATORS / BASELINES / MEASUREMENTS / FOLLOW_UPS | All | Exact delegated | Operational scope, subject to source/evidence sensitivity | No broad EPM access; only explicitly published safe impact summaries | Deny |
| ANNUAL_PERFORMANCE_REVIEWS | All | Exact delegated | Prepare/approve under workflow; private source material remains restricted | Published safe aggregate only if explicitly released | Deny |
| PERFORMANCE_RECOMMENDATIONS | All | Exact delegated | Operational recommendations within assigned authority | Assigned member may view/update own recommendation progress only; cannot change source, owner, approval, or final status | Deny |
| EPM_RECORD_HISTORY / VERSIONS / CORRECTION_LINKS / VERSION_DETAILS | All | Exact delegated technical role only if explicitly granted | No blanket access; only trusted workflow services and specifically authorized reviewers | Deny | Deny |

EPM-specific rules:
- Source and target records are independently authorized; an evaluation FK does not grant access to its project/program/member.
- Recorder cannot verify their own KPI/impact measurement.
- Preparer cannot approve their own committee review by default.
- Private comments, raw scores, evidence, snapshots, and audit metadata are restricted separately from safe published summaries.
- EPM history/version/helper tables are internal and not directly granted to client roles.
- Only verified/current measurements count in official reporting; publication is distinct from approval.

## 4. Module 5 — Meetings & Approvals

| Table family | SA | SY | DA | Member | Public |
|---|---|---|---|---|---|
| MEETINGS | All | Exact delegated | Full committee operational scope | Meetings where invited/participant or explicitly shared; public committee announcement only if published | Deny |
| MEETING_PARTICIPANTS | All | Exact delegated | Manage all participants | Own participant row only | Deny |
| MEETING_AGENDAS | All | Exact delegated | Full operational scope | Read agenda only for an accessible meeting | Deny |
| MEETING_MINUTES | All | Exact delegated | Prepare/review/approve per workflow | Read approved minutes only when participant or explicitly shared and no restricted content | Deny |
| MEETING_DECISIONS | All | Exact delegated | Manage decisions and linked task workflow | Read decisions assigned/shared to them; own task actions stay within task assignment scope | Deny |
| APPROVAL_POLICIES | All | Exact delegated technical config | No policy administration unless a distinct permission is granted | Deny | Deny |
| APPROVAL_REQUESTS / STEPS / DECISIONS | All | Exact delegated | Manage requests and assigned approval steps within module authority; requester may read own request | Requester reads own safe request status; assigned approver sees only assigned step and necessary context | Deny |

Meeting/approval rules:
- Approval routing is server-controlled; clients cannot choose an arbitrary approver or skip a step.
- Exactly one typed target FK per approval request; target is immutable after submission.
- Approver must be derived from approved policy/step assignment; role membership alone does not make every role holder an approver.
- A meeting decision linked to a task does not grant project/team access.
- Draft minutes and private approval comments remain restricted until the relevant workflow state permits disclosure.

## 5. Module 6 — Documents Management

| Table family | SA | SY | DA | Member | Public |
|---|---|---|---|---|---|
| DOCUMENT_CATEGORIES | All | Exact delegated | Manage | Read active safe category labels only | Deny |
| DOCUMENTS / DOCUMENT_VERSIONS | All | Exact delegated storage/admin | Operational management within scope and confidentiality; restricted documents require separate permission | Read only if independently authorized by source relationship and document policy | Deny |
| DOCUMENT_LINKS | All | Exact delegated | Manage operational links; link grants no access | Read link metadata only when both document and linked record are accessible | Deny |
| DOCUMENT_ACCESS_RULES | All | Exact delegated security permission | Manage only within approved operational authority; cannot grant beyond own ceiling | Deny | Deny |
| DOCUMENT_TAGS / DOCUMENT_TAG_LINKS | All | Exact delegated | Manage | Read tags on accessible documents | Deny |
| DOCUMENT_ACCESS_LOG | All | Exact delegated audit-like permission | No blanket access; access logs are sensitive | Deny | Deny |

Document rules:
- Confidentiality level and source-module permission are both enforced; the more restrictive rule wins.
- Access rules cannot elevate a subject beyond the grantor's permission/delegation ceiling.
- Signed URLs are short-lived and issued only after current authorization; storage keys are never exposed.
- Version promotion must prove current_version belongs to the same document.
- Access logs are append-only and must not leak storage secrets, tokens, or unnecessary personal data.
- A link, message attachment, deliverable relation, or survey file answer never grants access by itself.

## 6. Module 7 — Communication & Notifications

| Table family | SA | SY | DA | Member | Public |
|---|---|---|---|---|---|
| ANNOUNCEMENTS / TARGETS | All | Exact delegated | Create/update/publish/archive to committee scope | Read announcements targeted to them and currently published | Deny |
| COMMUNICATION_CHANNELS | All | Exact delegated | Manage operational channels | Read only channels where active member/participant | Deny |
| CHANNEL_MEMBERS | All | Exact delegated | Manage membership | Read own membership only | Deny |
| MESSAGES / ATTACHMENTS | All | Exact delegated moderation only | Manage/moderate within operational scope | Read/send within authorized channel; own message edits only within approved window; attached document authorization checked independently | Deny |
| MESSAGE_READ_STATUS | All | Exact delegated | Operational aggregate only; no arbitrary user impersonation | Read/write own read status only | Deny |
| NOTIFICATION_PREFERENCES | All | Exact delegated | Admin support only if permission; no silent preference override | Read/update own preferences only | Deny |
| NOTIFICATION_DELIVERY_LOG | All | Exact delegated technical diagnostics; no secrets | No blanket access; safe delivery status only when operationally necessary | Own safe notification delivery status only if product exposes it | Deny |
| IAM NOTIFICATIONS | All | Exact delegated only | Operational notification actions under policy | Own notifications only | Deny |

Communication rules:
- The existing IAM NOTIFICATIONS table remains the canonical notification source.
- Message/channel access is not project/team or EPM access.
- Moderation/deletion is soft state; audit trail is retained.
- Quiet hours and external delivery channels follow explicit preferences/provider policy; email/push remain disabled by default until separately configured.
- Notification payloads must not include restricted evaluation/document data unless recipient authorization is rechecked at delivery time.

## 7. Module 8 — Surveys Management

| Table family | SA | SY | DA | Member | External recipient / public |
|---|---|---|---|---|---|
| SURVEYS / SECTIONS / QUESTIONS / OPTIONS | All | Exact delegated | Manage operational surveys; publish/close per workflow | Read published survey definition only when targeted or public | Public sees only published public survey definition and safe questions |
| SURVEY_DISTRIBUTIONS / RECIPIENTS | All | Exact delegated | Manage targeted distribution | Own recipient/invitation status only | Token-bound recipient only; no recipient enumeration |
| SURVEY_RESPONSES / ANSWERS / ANSWER_OPTIONS | All incl identity where mode permits | Exact delegated sensitive permission only | Read identifiable responses only with separate permission; anonymous response content without identity linkage | Own submitted response only if identified mode and policy allows; never see other responses | Submit only through isolated intake; cannot read other responses |
| SURVEY_INVITATION_TOKENS | All via trusted service only | No raw token access | No raw token access | No direct access | Token hash only in DB; raw token shown once by trusted issuance flow |
| SURVEY_RESPONSE_LOG | All | Exact delegated security support only | No blanket access; restricted workflow diagnostics | Deny | Deny |

Survey rules:
- Public survey intake is isolated from the application API and internal tables.
- Anonymous mode must make response-to-recipient linkage technically impossible, not merely hide names in UI.
- Anonymous rows must not store recipient_id or direct identity reference.
- Invitation tokens are random, hashed at rest, expiring, single-use/revocable; never logged raw.
- Respondents cannot enumerate recipients, responses, survey analytics, or other people's answers.
- File answers use central Documents authorization and malware scanning; do not expose a document ID as an access token.
- Identified/confidential/anonymous modes have distinct access behavior; final mapping must be fixed before DDL.

## 8. Module 9 — Reports & Analytics

| Table family | SA | SY | DA | Member | Public |
|---|---|---|---|---|---|
| REPORT_DEFINITIONS / FILTERS | All | Exact delegated technical config | View/execute allowed reports within committee scope; configure only with explicit permission | Only published/assigned safe reports | Deny |
| REPORT_SCHEDULES | All | Exact delegated | Manage schedules within committee scope, subject to recipient authorization | Own schedule only if feature explicitly enabled | Deny |
| REPORT_EXPORT_LOG | All | No export access; technical diagnostics only if explicitly delegated without data | No export permission in v1 | Deny | Deny |
| DASHBOARD_DEFINITIONS / WIDGETS | All | Exact delegated | View/manage within operational scope | Assigned safe dashboard only | Deny |
| DASHBOARD_USER_PREFERENCES | All | Exact delegated | Manage only as permitted; cannot impersonate preference owner | Own preferences only | Deny |

Reporting rules:
- Reports query only allowlisted safe projections and authorized aggregates; no arbitrary SQL/table/source/filter fragments.
- Each data source and filter is re-authorized at execution time, not only when the report definition is saved.
- Export remains Super Admin only. Deputy Admin's operational authority does not imply export.
- Scheduled recipients are revalidated at delivery time; revocation removes future delivery access.
- Export artifacts live in private storage, use short-lived URLs, and have retention policy; logs must not contain sensitive result payloads.

## 9. Implementation/test requirements

Before RLS DDL:
1. Map every physical table/column to permission keys, row scope, field sensitivity, and lifecycle action.
2. Resolve ambiguous member/trainee/participant relationships and public survey recipient model.
3. Implement trusted actor helpers in a non-exposed schema with strict EXECUTE grants and safe search_path.
4. Keep internal history, version, invitation-token, access-log, and delivery-log tables inaccessible directly to client roles unless a narrow safe view is approved.
5. Create positive and negative tests for each role/table/action, including cross-committee, cross-project, cross-trainee, cross-survey, and cross-document attempts.
6. Test immediate/maximum revocation freshness, token expiry/replay, anonymous response non-linkability, signed URL expiry, message attachment access, and report export denial.
7. Keep RLS and Data API grants deny-by-default until the trusted authorization implementation is ready.

**Readiness:** This matrix is a source-aligned authorization design increment. It is not policy SQL and does not change live Supabase. The final matrix must be reconciled against closed physical dictionaries and approved permission keys before implementation.
