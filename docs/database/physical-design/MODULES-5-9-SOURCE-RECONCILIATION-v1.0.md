# TR Hub — Source Reconciliation: Modules 5–9 v1.0

**Prepared:** 2026-12-08  
**Repository:** `mohamedsalah554/Tr-hub`  
**Target:** PostgreSQL 17.12 / `trhub`  
**Status:** Source recovered and reconciled against approved-project context. This is a physical-design working register, not DDL authorization.

## 1. Source and approval precedence

The recovered Library artifact `TR_Hub_Master_Database_Design_v1.0_Review_Draft.docx` contains detailed table/field proposals for modules 5–9. The document itself was labelled a final review draft and did not independently confer approval. The project approval history supplied for this continuation states that groups 5–9 were subsequently approved by the user. Accordingly:
- The user's later approval is the authority for group approval.
- The recovered v1.0 artifact is used as the detailed source for names, proposed fields, types, checks, and relationships where those details were present.
- Any source item labelled unresolved or described below as a reconciliation gap remains unresolved; it is not silently promoted into an approved behavior.
- No field or table is deleted merely because the draft did not list it.

## 2. Module 5 — Meetings & Approvals

### 2.1 Recovered entity inventory (9)

1. `MEETINGS`
2. `MEETING_PARTICIPANTS`
3. `MEETING_AGENDAS`
4. `MEETING_MINUTES`
5. `MEETING_DECISIONS`
6. `APPROVAL_POLICIES`
7. `APPROVAL_REQUESTS`
8. `APPROVAL_STEPS`
9. `APPROVAL_DECISIONS`

### 2.2 Recovered field/type dictionary

| Table | Recovered fields and constraints |
|---|---|
| MEETINGS | id UUID PK; title TEXT NOT NULL; meeting_type TEXT; starts_at TIMESTAMPTZ NOT NULL; ends_at TIMESTAMPTZ NOT NULL with ends_at > starts_at; location TEXT NULL; meeting_url TEXT NULL; organizer_member_id UUID FK -> MEMBERS NOT NULL; status TEXT CHECK(Draft, Scheduled, Completed, Cancelled, Postponed); notes TEXT NULL. |
| MEETING_PARTICIPANTS | id UUID PK; meeting_id UUID FK NOT NULL; member_id UUID FK NOT NULL; invitation_status TEXT; attendance_status TEXT CHECK(Present, Absent, Excused, NULL); response_at TIMESTAMPTZ NULL; UNIQUE(meeting_id, member_id). |
| MEETING_AGENDAS | id UUID PK; meeting_id UUID FK NOT NULL; title TEXT NOT NULL; description TEXT NULL; sequence_no INTEGER NOT NULL CHECK > 0; presenter_member_id UUID FK NULL; UNIQUE(meeting_id, sequence_no). |
| MEETING_MINUTES | id UUID PK; meeting_id UUID FK UNIQUE NOT NULL; minutes_document_id UUID FK -> DOCUMENTS NULL; prepared_by UUID FK -> USER_ACCOUNTS NOT NULL; reviewed_by UUID FK -> USER_ACCOUNTS NULL; status TEXT CHECK(Draft, Under_Review, Approved); approved_at TIMESTAMPTZ NULL. |
| MEETING_DECISIONS | id UUID PK; meeting_id UUID FK NOT NULL; decision_text TEXT NOT NULL; owner_member_id UUID FK -> MEMBERS NULL; due_date DATE NULL; status TEXT CHECK(Open, In_Progress, Completed, Cancelled); linked_task_id UUID FK -> TASKS NULL. |
| APPROVAL_POLICIES | id UUID PK; policy_key TEXT NOT NULL; module_key TEXT NOT NULL; operation_key TEXT NOT NULL; version INTEGER NOT NULL CHECK > 0; is_enabled BOOLEAN DEFAULT false; effective_from TIMESTAMPTZ NOT NULL; effective_to TIMESTAMPTZ NULL; UNIQUE(policy_key, version). |
| APPROVAL_REQUESTS | id UUID PK; policy_id UUID FK NOT NULL; requester_user_id UUID FK -> USER_ACCOUNTS NOT NULL; entity_type TEXT NOT NULL; typed nullable FKs project_id/program_id/meeting_id/document_id/survey_id; status TEXT CHECK(Draft, Pending, Approved, Rejected, Returned, Cancelled); submitted_at TIMESTAMPTZ NULL; CHECK exactly one typed FK populated and matching entity_type. |
| APPROVAL_STEPS | id UUID PK; request_id UUID FK NOT NULL; step_order SMALLINT NOT NULL CHECK > 0; approver_user_id UUID FK -> USER_ACCOUNTS NULL; approver_role_id UUID FK -> SYSTEM_ROLES NULL; status TEXT CHECK(Waiting, Pending, Approved, Rejected, Returned, Skipped); CHECK exactly one approver user or role; UNIQUE(request_id, step_order). |
| APPROVAL_DECISIONS | id UUID PK; step_id UUID FK NOT NULL; decision TEXT CHECK(Approved, Rejected, Returned); comments TEXT NULL; decided_by UUID FK -> USER_ACCOUNTS NOT NULL; decided_at TIMESTAMPTZ NOT NULL; UNIQUE(step_id, decided_at). |

### 2.3 Cross-module resolution

- Meeting decisions may reference the central `TASKS` record; do not create a separate task system.
- Meeting minutes may reference the central `DOCUMENTS` library; no duplicate meeting attachment/document store.
- Approval requests use typed nullable foreign keys plus an exactly-one CHECK; no writable polymorphic `entity_type + entity_id` pair.
- The draft's approval target list currently covers projects, programs, meetings, documents, and surveys. Adding another target requires a schema change and explicit change control.

### 2.4 Physical gaps to close

Exact lifecycle transition edges, invitation-status values, meeting-type catalogue, cancellation/postponement rules, approval policy selection/version semantics, delegation/recusal rules, and whether a decision can produce more than one task are not fully defined in the recovered field table. Confirm actor/audit columns and delete behavior per FK. Do not infer that an approval decision itself grants module access.

## 3. Module 6 — Documents Management

### 3.1 Recovered entity inventory (8)

1. `DOCUMENT_CATEGORIES`
2. `DOCUMENTS`
3. `DOCUMENT_VERSIONS`
4. `DOCUMENT_LINKS`
5. `DOCUMENT_ACCESS_RULES`
6. `DOCUMENT_TAGS`
7. `DOCUMENT_TAG_LINKS`
8. `DOCUMENT_ACCESS_LOG`

### 3.2 Recovered field/type dictionary

| Table | Recovered fields and constraints |
|---|---|
| DOCUMENT_CATEGORIES | id UUID PK; name TEXT NOT NULL; parent_category_id UUID self-FK NULL; description TEXT NULL; is_active BOOLEAN DEFAULT true; UNIQUE(parent_category_id, name). |
| DOCUMENTS | id UUID PK; title TEXT NOT NULL; description TEXT NULL; category_id UUID FK; reference_number TEXT NULL UNIQUE; confidentiality_level TEXT CHECK(Public_Internal, Internal, Confidential, Highly_Confidential); current_version_id UUID FK -> DOCUMENT_VERSIONS NULL; owner_user_id UUID FK -> USER_ACCOUNTS NOT NULL; status TEXT CHECK(Active, Archived, Restricted). |
| DOCUMENT_VERSIONS | id UUID PK; document_id UUID FK NOT NULL; version_number INTEGER NOT NULL CHECK > 0; storage_key TEXT NOT NULL UNIQUE; original_file_name TEXT NOT NULL; mime_type TEXT NOT NULL; file_size BIGINT NOT NULL CHECK >= 0; checksum_sha256 CHAR(64) NOT NULL; uploaded_by UUID FK -> USER_ACCOUNTS NOT NULL; uploaded_at TIMESTAMPTZ NOT NULL; UNIQUE(document_id, version_number). |
| DOCUMENT_LINKS | id UUID PK; document_id UUID FK NOT NULL; exactly one typed nullable FK among project_id/program_id/session_id/meeting_id/task_id/member_id/survey_id; purpose TEXT NULL; linked_by UUID FK -> USER_ACCOUNTS NOT NULL; linked_at TIMESTAMPTZ NOT NULL; CHECK exactly one reference. |
| DOCUMENT_ACCESS_RULES | id UUID PK; document_id UUID FK NOT NULL; subject_type TEXT CHECK(User, Role, Position); exactly one nullable user_id/role_id/position_id FK; permission TEXT CHECK(View, Download, Manage); expires_at TIMESTAMPTZ NULL; CHECK exactly one subject. |
| DOCUMENT_TAGS | id UUID PK; tag_name TEXT NOT NULL; normalized_tag_name TEXT NOT NULL UNIQUE. |
| DOCUMENT_TAG_LINKS | id UUID PK; document_id UUID FK NOT NULL; tag_id UUID FK NOT NULL; UNIQUE(document_id, tag_id). |
| DOCUMENT_ACCESS_LOG | id UUID PK; document_id UUID FK NOT NULL; user_id UUID FK -> USER_ACCOUNTS NOT NULL; action TEXT CHECK(View, Download, Preview, Denied); accessed_at TIMESTAMPTZ NOT NULL; result TEXT NULL. |

### 3.3 Recovered architecture decisions

- Files live in private Object Storage; PostgreSQL stores metadata, storage key, and checksum only.
- No permanent public links for sensitive files; use short-lived signed URLs.
- `DOCUMENTS.current_version_id` is nullable to avoid a mandatory circular insert. A trigger/transaction check must prove the selected version belongs to the same document.
- The central `DOCUMENT_LINKS` uses typed nullable FKs and an exactly-one CHECK. It replaces duplicate attachment tables in other modules.
- `DOCUMENT_ACCESS_RULES` is an additional restriction layer, not a way to exceed module permissions. A link or file possession never grants access by itself.
- File type/size checks, malware scanning, storage-key secrecy, and access logging are required trusted workflows.

### 3.4 Physical gaps to close

The exact retention policy semantics, confidentiality-to-permission mapping, category uniqueness for NULL parent rows, document ownership transfer, version promotion/rollback rules, access-rule precedence/revocation, and access-log retention period remain to be finalized. A partial unique index may be required for root category names because ordinary UNIQUE treats NULL values specially. Confirm whether access log events must be append-only and whether denied events can be recorded without a document read.

## 4. Module 7 — Communication & Notifications

### 4.1 Recovered entity inventory (9 new tables)

1. `ANNOUNCEMENTS`
2. `ANNOUNCEMENT_TARGETS`
3. `COMMUNICATION_CHANNELS`
4. `CHANNEL_MEMBERS`
5. `MESSAGES`
6. `MESSAGE_ATTACHMENTS`
7. `MESSAGE_READ_STATUS`
8. `NOTIFICATION_PREFERENCES`
9. `NOTIFICATION_DELIVERY_LOG`

The existing IAM `NOTIFICATIONS` table remains the single canonical notification record. Do not create a second `NOTIFICATIONS` table.

### 4.2 Recovered field/type dictionary

| Table | Recovered fields and constraints |
|---|---|
| ANNOUNCEMENTS | id UUID PK; title TEXT NOT NULL; body TEXT NOT NULL; priority TEXT CHECK(Low, Normal, High, Urgent); published_at TIMESTAMPTZ NULL; expires_at TIMESTAMPTZ NULL; created_by UUID FK -> USER_ACCOUNTS NOT NULL; status TEXT CHECK(Draft, Published, Expired, Archived). |
| ANNOUNCEMENT_TARGETS | id UUID PK; announcement_id UUID FK NOT NULL; target_type TEXT CHECK(All_Members, Member, Role, Position); typed nullable member_id/role_id/position_id FKs; CHECK target reference matches target_type. |
| COMMUNICATION_CHANNELS | id UUID PK; name TEXT NOT NULL; description TEXT NULL; channel_type TEXT CHECK(Committee, Project, Training, Announcement); created_by UUID FK -> USER_ACCOUNTS NOT NULL; status TEXT CHECK(Active, Archived). |
| CHANNEL_MEMBERS | id UUID PK; channel_id UUID FK NOT NULL; member_id UUID FK NOT NULL; joined_at TIMESTAMPTZ NOT NULL; left_at TIMESTAMPTZ NULL; membership_status; UNIQUE(channel_id, member_id). |
| MESSAGES | id UUID PK; channel_id UUID FK NOT NULL; sender_user_id UUID FK -> USER_ACCOUNTS NOT NULL; body TEXT NOT NULL; reply_to_message_id UUID self-FK NULL; sent_at TIMESTAMPTZ NOT NULL; edited_at TIMESTAMPTZ NULL; status TEXT CHECK(Active, Deleted_By_Sender, Moderated). |
| MESSAGE_ATTACHMENTS | id UUID PK; message_id UUID FK NOT NULL; document_id UUID FK -> DOCUMENTS NOT NULL; UNIQUE(message_id, document_id). |
| MESSAGE_READ_STATUS | id UUID PK; message_id UUID FK NOT NULL; user_id UUID FK -> USER_ACCOUNTS NOT NULL; read_at TIMESTAMPTZ NOT NULL; UNIQUE(message_id, user_id). |
| NOTIFICATION_PREFERENCES | id UUID PK; user_id UUID FK -> USER_ACCOUNTS NOT NULL; event_type TEXT NOT NULL; in_app_enabled BOOLEAN DEFAULT true; email_enabled BOOLEAN DEFAULT false; push_enabled BOOLEAN DEFAULT false; quiet_hours_start TIME NULL; quiet_hours_end TIME NULL; UNIQUE(user_id, event_type). |
| NOTIFICATION_DELIVERY_LOG | id UUID PK; notification_id UUID FK -> NOTIFICATIONS NOT NULL; channel TEXT CHECK(In_App, Email, Push); status TEXT CHECK(Queued, Sent, Delivered, Failed, Skipped); attempted_at TIMESTAMPTZ NOT NULL; delivered_at TIMESTAMPTZ NULL; failure_code TEXT NULL. |

### 4.3 Recovered architecture decisions and gaps

- `NOTIFICATIONS` remains the central notification record from IAM; this module adds preferences and delivery attempts only.
- Messages/announcements are not audit-log substitutes.
- Email and push are disabled by default; activation requires a defined provider and privacy policy.
- The exact `CHANNEL_MEMBERS.membership_status` value set, announcement expiry automation, message edit window, moderation authority, channel scope derivation, delivery retry/idempotency strategy, and preference behavior during quiet hours remain to be specified.
- Verify the channel/recipient scope on the trusted server; channel membership is not an authorization grant to unrelated project or evaluation data.

## 5. Module 8 — Surveys Management

### 5.1 Recovered entity inventory (11)

1. `SURVEYS`
2. `SURVEY_SECTIONS`
3. `SURVEY_QUESTIONS`
4. `SURVEY_QUESTION_OPTIONS`
5. `SURVEY_DISTRIBUTIONS`
6. `SURVEY_RECIPIENTS`
7. `SURVEY_RESPONSES`
8. `SURVEY_ANSWERS`
9. `SURVEY_ANSWER_OPTIONS`
10. `SURVEY_INVITATION_TOKENS`
11. `SURVEY_RESPONSE_LOG`

### 5.2 Recovered field/type dictionary

| Table | Recovered fields and constraints |
|---|---|
| SURVEYS | id UUID PK; title TEXT NOT NULL; description TEXT NULL; survey_type TEXT CHECK(TNA, Session_Feedback, Program_Feedback, Impact, Member_Pulse, External); anonymity_mode TEXT CHECK(Anonymous, Identified, Confidential); status TEXT CHECK(Draft, Published, Open, Closed, Archived); opens_at/closes_at TIMESTAMPTZ NULL; CHECK(closes_at > opens_at when both set); created_by UUID FK -> USER_ACCOUNTS NOT NULL. |
| SURVEY_SECTIONS | id UUID PK; survey_id UUID FK NOT NULL; title TEXT NOT NULL; description TEXT NULL; sequence_no INTEGER NOT NULL; UNIQUE(survey_id, sequence_no). |
| SURVEY_QUESTIONS | id UUID PK; section_id UUID FK NOT NULL; question_text TEXT NOT NULL; question_type TEXT CHECK(Single_Choice, Multiple_Choice, Short_Text, Long_Text, Numeric_Rating, Satisfaction, Yes_No, Date, File); is_required BOOLEAN DEFAULT false; sequence_no INTEGER NOT NULL; min_value/max_value NUMERIC NULL; UNIQUE(section_id, sequence_no). |
| SURVEY_QUESTION_OPTIONS | id UUID PK; question_id UUID FK NOT NULL; option_text TEXT NOT NULL; option_value TEXT NOT NULL; sequence_no INTEGER NOT NULL; UNIQUE(question_id, option_value). |
| SURVEY_DISTRIBUTIONS | id UUID PK; survey_id UUID FK NOT NULL; distribution_method TEXT CHECK(Manual, Public_Link, Targeted); target_definition JSONB NULL; distributed_by UUID FK -> USER_ACCOUNTS NOT NULL; distributed_at TIMESTAMPTZ NOT NULL. |
| SURVEY_RECIPIENTS | id UUID PK; distribution_id UUID FK NOT NULL; recipient_member_id UUID FK -> MEMBERS NULL; recipient_trainee_id UUID FK -> TRAINEES NULL; invitation_status TEXT CHECK(Pending, Sent, Opened, Responded, Revoked); responded_at TIMESTAMPTZ NULL; CHECK one recipient identity or public recipient according to distribution type. |
| SURVEY_RESPONSES | id UUID PK; survey_id UUID FK NOT NULL; recipient_id UUID FK -> SURVEY_RECIPIENTS NULL; respondent_label TEXT NULL; status TEXT CHECK(In_Progress, Submitted, Invalidated); submitted_at TIMESTAMPTZ NOT NULL; anonymous responses must not carry a linkable recipient_id. |
| SURVEY_ANSWERS | id UUID PK; response_id UUID FK NOT NULL; question_id UUID FK NOT NULL; answer_text TEXT NULL; answer_number NUMERIC NULL; answer_date DATE NULL; answer_document_id UUID FK -> DOCUMENTS NULL; UNIQUE(response_id, question_id). |
| SURVEY_ANSWER_OPTIONS | id UUID PK; answer_id UUID FK -> SURVEY_ANSWERS NOT NULL; option_id UUID FK -> SURVEY_QUESTION_OPTIONS NOT NULL; UNIQUE(answer_id, option_id). |
| SURVEY_INVITATION_TOKENS | id UUID PK; recipient_id UUID FK -> SURVEY_RECIPIENTS NOT NULL; token_hash TEXT NOT NULL UNIQUE; expires_at TIMESTAMPTZ NOT NULL; used_at TIMESTAMPTZ NULL; revoked_at TIMESTAMPTZ NULL. |
| SURVEY_RESPONSE_LOG | id UUID PK; response_id UUID FK -> SURVEY_RESPONSES NOT NULL; action TEXT NOT NULL; actor_user_id UUID FK -> USER_ACCOUNTS NULL; occurred_at TIMESTAMPTZ NOT NULL; reason TEXT NULL. |

### 5.3 Recovered privacy/security decisions

- Store only invitation-token hashes, never raw tokens.
- Anonymous mode must prevent technical linkage between respondent identity and answer content, not merely hide a name in the UI.
- Avoid storing IP address or full user-agent unless a narrowly defined security need and retention policy justify it.
- Public survey intake is an isolated, limited surface; it does not grant application access or expose internal tables.
- Multi-select answers use `SURVEY_ANSWER_OPTIONS`; do not store structured answer sets as opaque JSON.
- The centralized survey module is reused for training feedback and impact; do not create parallel evaluation survey tables.

### 5.4 Physical gaps to close

The exact rule for public recipients versus no recipient row, whether `submitted_at` may be NULL for In_Progress responses, how confidential differs from identified, answer validation by question type, file-answer scanning/authorization, multiple submissions, response reopening, and retention/anonymization workflows require explicit resolution. The source's recipient CHECK is semantically incomplete and must be made precise before DDL.

## 6. Module 9 — Reports & Analytics

### 6.1 Recovered entity inventory (7)

1. `REPORT_DEFINITIONS`
2. `REPORT_FILTERS`
3. `REPORT_SCHEDULES`
4. `REPORT_EXPORT_LOG`
5. `DASHBOARD_DEFINITIONS`
6. `DASHBOARD_WIDGETS`
7. `DASHBOARD_USER_PREFERENCES`

### 6.2 Recovered field/type dictionary

| Table | Recovered fields and constraints |
|---|---|
| REPORT_DEFINITIONS | id UUID PK; report_key TEXT NOT NULL UNIQUE; name TEXT NOT NULL; description TEXT NULL; data_source_key TEXT NOT NULL; required_permission_key TEXT NOT NULL; is_active BOOLEAN DEFAULT true. |
| REPORT_FILTERS | id UUID PK; report_id UUID FK NOT NULL; filter_key TEXT NOT NULL; label TEXT NOT NULL; data_type TEXT CHECK(Text, Number, Date, Boolean, Enum); configuration JSONB NULL; UNIQUE(report_id, filter_key). |
| REPORT_SCHEDULES | id UUID PK; report_id UUID FK NOT NULL; frequency TEXT CHECK(Daily, Weekly, Monthly, Quarterly); schedule_config JSONB NOT NULL; recipients_config JSONB NOT NULL; created_by UUID FK -> USER_ACCOUNTS NOT NULL; is_active BOOLEAN DEFAULT true. |
| REPORT_EXPORT_LOG | id UUID PK; report_id UUID FK NOT NULL; requested_by UUID FK -> USER_ACCOUNTS NOT NULL; format TEXT CHECK(PDF, XLSX, CSV); filter_snapshot JSONB NULL; requested_at TIMESTAMPTZ NOT NULL; completed_at TIMESTAMPTZ NULL; status TEXT CHECK(Queued, Processing, Completed, Failed); storage_key TEXT NULL. |
| DASHBOARD_DEFINITIONS | id UUID PK; dashboard_key TEXT NOT NULL UNIQUE; name TEXT NOT NULL; description TEXT NULL; required_permission_key TEXT NULL; is_default BOOLEAN DEFAULT false; created_by UUID FK -> USER_ACCOUNTS NOT NULL. |
| DASHBOARD_WIDGETS | id UUID PK; dashboard_id UUID FK NOT NULL; widget_key TEXT NOT NULL; widget_type TEXT NOT NULL; data_source_key TEXT NOT NULL; layout_config JSONB NOT NULL; display_order INTEGER NOT NULL; UNIQUE(dashboard_id, widget_key). |
| DASHBOARD_USER_PREFERENCES | id UUID PK; user_id UUID FK -> USER_ACCOUNTS NOT NULL; dashboard_id UUID FK -> DASHBOARD_DEFINITIONS NOT NULL; preference_config JSONB NOT NULL; updated_at TIMESTAMPTZ NOT NULL; UNIQUE(user_id, dashboard_id). |

### 6.3 Recovered architecture decisions and gaps

- Reports are based on authorized source views/queries; they are not new operational sources of truth.
- Report data sources and filters must be allowlisted server-side; never accept arbitrary SQL, table names, or unrestricted query fragments from the client.
- Report/export access is permission-gated. The approved project permission decision keeps export restricted; current role scope is not broadened by this source artifact.
- Export files use private storage and short-lived access; logs preserve requester, filters snapshot, status, and timestamps.
- Dashboards are safe projections; widget configuration cannot bypass source permissions.

Open items: exact report data-source registry, permitted filter operators/ranges, schedule timezone and DST semantics, recipient authorization/revalidation, retention of export artifacts, whether exports are enabled for any role besides Super Admin, and the exact permission keys. JSONB remains limited to configuration/snapshots, not relational data or answer sets.

## 7. Consolidated dependency graph

| Child table / feature | Parent dependencies |
|---|---|
| MEETING_PARTICIPANTS | MEETINGS, MEMBERS |
| MEETING_AGENDAS | MEETINGS, MEMBERS (optional presenter) |
| MEETING_MINUTES | MEETINGS, DOCUMENTS, USER_ACCOUNTS |
| MEETING_DECISIONS | MEETINGS, MEMBERS, TASKS |
| APPROVAL_POLICIES | IAM permission/policy vocabulary |
| APPROVAL_REQUESTS | APPROVAL_POLICIES, USER_ACCOUNTS, typed Projects/Training/Meetings/Documents/Surveys targets |
| APPROVAL_STEPS | APPROVAL_REQUESTS, SYSTEM_ROLES, USER_ACCOUNTS |
| APPROVAL_DECISIONS | APPROVAL_STEPS, USER_ACCOUNTS |
| DOCUMENT_CATEGORIES | self-reference |
| DOCUMENTS | DOCUMENT_CATEGORIES, USER_ACCOUNTS, DOCUMENT_VERSIONS |
| DOCUMENT_VERSIONS | DOCUMENTS, USER_ACCOUNTS, private object storage |
| DOCUMENT_LINKS | DOCUMENTS plus Projects/Training/Meetings/Tasks/Members/Surveys |
| DOCUMENT_ACCESS_RULES | DOCUMENTS, USER_ACCOUNTS, SYSTEM_ROLES, ORGANIZATIONAL_POSITIONS |
| DOCUMENT_TAG_LINKS | DOCUMENTS, DOCUMENT_TAGS |
| DOCUMENT_ACCESS_LOG | DOCUMENTS, USER_ACCOUNTS |
| ANNOUNCEMENTS | USER_ACCOUNTS |
| ANNOUNCEMENT_TARGETS | ANNOUNCEMENTS, MEMBERS, SYSTEM_ROLES, ORGANIZATIONAL_POSITIONS |
| COMMUNICATION_CHANNELS | USER_ACCOUNTS; optional typed context link to project/training requires explicit FK decision |
| CHANNEL_MEMBERS | COMMUNICATION_CHANNELS, MEMBERS |
| MESSAGES | COMMUNICATION_CHANNELS, USER_ACCOUNTS, self-reply |
| MESSAGE_ATTACHMENTS | MESSAGES, DOCUMENTS |
| MESSAGE_READ_STATUS | MESSAGES, USER_ACCOUNTS |
| NOTIFICATION_PREFERENCES | USER_ACCOUNTS |
| NOTIFICATION_DELIVERY_LOG | existing IAM NOTIFICATIONS |
| SURVEY_SECTIONS | SURVEYS |
| SURVEY_QUESTIONS | SURVEY_SECTIONS |
| SURVEY_QUESTION_OPTIONS | SURVEY_QUESTIONS |
| SURVEY_DISTRIBUTIONS | SURVEYS, USER_ACCOUNTS |
| SURVEY_RECIPIENTS | SURVEY_DISTRIBUTIONS, MEMBERS, TRAINEES |
| SURVEY_RESPONSES | SURVEYS, optional SURVEY_RECIPIENTS |
| SURVEY_ANSWERS | SURVEY_RESPONSES, SURVEY_QUESTIONS, DOCUMENTS |
| SURVEY_ANSWER_OPTIONS | SURVEY_ANSWERS, SURVEY_QUESTION_OPTIONS |
| SURVEY_INVITATION_TOKENS | SURVEY_RECIPIENTS |
| SURVEY_RESPONSE_LOG | SURVEY_RESPONSES, USER_ACCOUNTS |
| REPORT_FILTERS / REPORT_SCHEDULES / REPORT_EXPORT_LOG | REPORT_DEFINITIONS, USER_ACCOUNTS |
| DASHBOARD_WIDGETS | DASHBOARD_DEFINITIONS |
| DASHBOARD_USER_PREFERENCES | DASHBOARD_DEFINITIONS, USER_ACCOUNTS |

## 8. Cross-module implementation order (provisional until complete graph)

1. IAM (existing baseline).
2. Planning & Projects and Training Management parent entities.
3. Documents Management (because multiple modules depend on DOCUMENTS).
4. Meetings & Approvals.
5. Communication & Notifications.
6. Surveys Management (depends on trainees and documents).
7. EPM (depends on projects, tasks, training programs, documents).
8. Reports & Analytics (last; reads approved safe projections).

This is a dependency-aware planning order, not migration authorization. Final topological order must be generated from the completed FK graph, including deferred/circular constraints.

## 9. Global physical rules and security boundaries

- UUID primary keys with `gen_random_uuid()`; timestamps in UTC as TIMESTAMPTZ; DATE for date-only concepts.
- Prefer TEXT + CHECK for evolving statuses; do not invent enum types.
- FK delete behavior defaults to RESTRICT for historical business data; any cascade must be justified for a true dependent child and approved.
- No hard deletion of historical records; archive/correct/revoke workflows preserve history.
- Add created/updated/archived actor/time fields only where lifecycle permits; finalize per-table actor/nullability matrix.
- RLS enabled on every exposed table; internal helper/history tables remain ungranted to clients unless a specific safe interface is approved.
- FK/linkage/participation is never an authorization grant.
- All workflow transitions, actor identity, timestamps, approvals, token checks, and exports are trusted-server controlled.
- No direct public access except the isolated published-public-survey intake contract.
- Do not expose emails; username + password remains dependent on the separately required secure Auth Gateway proof of concept.

## 10. Remaining blockers before DDL

1. Complete per-table nullability/default and actor/audit matrix across all 9 groups.
2. Resolve the listed functional gaps (especially survey anonymous/public recipient model, document retention/access, approval target lifecycle, communication scope, report export permissions).
3. Reconcile exact RLS record/field/action matrix with all role decisions and the existing IAM schema.
4. Complete cross-module FK graph and detect cycles/deferred constraints.
5. Recover/verify migration provenance for historical migrations 0002–0010; do not reconstruct them from names.
6. Build isolated PostgreSQL/Supabase tests for constraints, state machines, concurrency, file authorization, anonymous surveys, delivery idempotency, export controls, and RLS positive/negative cases.
7. Obtain separate explicit implementation approval after showing the complete migration plan and test results.

**No live Supabase schema, RLS, grant, Auth setting, user, or data was changed while preparing this reconciliation.**
