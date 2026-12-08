# Training Management — Physical Data Dictionary v1.0 (Source-Reconciled)

**Prepared:** 2026-12-08  
**Target:** PostgreSQL 17.12 / `trhub`  
**Status:** Recovered approved logical inventory and core fields; physical gaps explicitly open. Not executable DDL.

## 1. Approved entity inventory (18)

1. TRAINING_PROGRAMS
2. TRAINERS
3. TRAINER_SPECIALTIES
4. TRAINER_QUALIFICATIONS
5. TRAINER_EXPERIENCES
6. TRAINER_CERTIFICATIONS
7. PROGRAM_TRAINERS
8. TRAINING_SESSIONS
9. SESSION_TRAINERS
10. TRAINEES
11. ENROLLMENTS
12. TRAINEE_IMPORT_BATCHES
13. TRAINEE_IMPORT_ROWS
14. ATTENDANCE
15. ATTENDANCE_CORRECTION_LOG
16. PERFORMANCE_EVALUATION_CRITERIA
17. TRAINEE_PERFORMANCE_EVALUATIONS
18. TRAINEE_PERFORMANCE_SCORES

## 2. Source-confirmed core field dictionary

The v0.9 unified ERD/data dictionary labels Training Management v1.0 approved and states that trainees are separate from members/user accounts and that enrollment/attendance are managed by authorized committee users. Fields below are transcribed from that source. Types/nullability/defaults are not added unless explicitly supported.

| Table | Source-confirmed core fields | Confirmed relationship / behavior |
|---|---|---|
| TRAINING_PROGRAMS | id; title; program_type; delivery_mode; max_capacity; target_count; registration_open_at; registration_close_at; start_date; end_date; status | delivery_mode values In_Person/Online/Hybrid. Program audience categories Committee_Members/Entity_Members/External. |
| TRAINERS | id; name; category; member_id nullable; phone; contact_data; status | Internal trainer links to member; external trainer does not require account. |
| TRAINER_SPECIALTIES | id; trainer_id; specialty | Multiple specialties per trainer. |
| TRAINER_QUALIFICATIONS | id; trainer_id; qualification; document_id nullable | Qualification evidence uses central DOCUMENTS library. |
| TRAINER_EXPERIENCES | id; trainer_id; organization; role; period; description | Multiple experience rows per trainer. |
| TRAINER_CERTIFICATIONS | id; trainer_id; certification; issuer; date; document_id nullable | Certificates use central DOCUMENTS library. |
| PROGRAM_TRAINERS | id; program_id; trainer_id; role | Supports multiple trainers per program. |
| TRAINING_SESSIONS | id; program_id; title; start_at; end_at; venue; meeting_url; delivery_mode; status | Session delivery mode is independent from program delivery mode. |
| SESSION_TRAINERS | id; session_id; trainer_id; role | Defines trainers for each session. |
| TRAINEES | id; name; phone; contact_data; category; member_id nullable; status | No login account for trainee. A committee member may be linked to a trainee record. |
| ENROLLMENTS | id; program_id; trainee_id; status; registered_at | One enrollment per trainee/program. Exact approved status vocabulary must be preserved from decision record; not reconstructed here. |
| TRAINEE_IMPORT_BATCHES | id; source_file; uploaded_by; imported_at; status | Batch-level bulk import record. |
| TRAINEE_IMPORT_ROWS | id; batch_id; row_number; raw_data; validation_status; matched_trainee_id nullable; error_message | Preview, duplicate prevention, row validation, and error report. |
| ATTENDANCE | id; session_id; trainee_id; status; recorded_at; recorded_by | UNIQUE(session_id, trainee_id); attendance requires enrollment in the same program. |
| ATTENDANCE_CORRECTION_LOG | id; attendance_id; old_status; new_status; corrected_by; reason; corrected_at | Correction reason mandatory; correction restricted to Super Admin; preserve before/after. |
| PERFORMANCE_EVALUATION_CRITERIA | id; criterion_name; description; is_active | Criteria for trainee evaluation. |
| TRAINEE_PERFORMANCE_EVALUATIONS | id; trainee_id; program_id; session_id nullable; evaluator; type; evaluated_at | Supports per-session and final evaluation. |
| TRAINEE_PERFORMANCE_SCORES | id; evaluation_id; criterion_id; score; notes | Scores belong to a specific evaluation criterion. |

## 3. Approved behavior and security invariants

- A trainee is not an IAM member or user account by default. External trainees have no system login.
- A committee member may have a trainee record through nullable unique `member_id`; a single person can participate as a committee member and trainee without duplicating their member identity.
- Internal trainers may link to a member. External trainers do not require user accounts.
- Program audience categories: `Committee_Members`, `Entity_Members`, `External`.
- Program delivery modes: `In_Person`, `Online`, `Hybrid`.
- A session's delivery mode is independently stored and may differ from the program-level delivery mode.
- Enrollment and attendance are separate entities. One enrollment per trainee/program; one attendance row per trainee/session.
- Attendance is valid only when the trainee is enrolled in the same parent program as the session.
- Attendance corrections require a reason and must preserve old/new status, actor, and timestamp. Correction is restricted to Super Admin.
- Evaluation result fields and evaluator-private notes must remain separately authorized. Enrollment, attendance, or trainer status does not grant access to restricted evaluation data.
- Trainers, trainees, and training records do not receive account permissions by association.
- Files/certificates reference the central Documents library; do not store file bytes or create a second document repository.

## 4. Cross-module dependencies

| Table | Parent dependencies |
|---|---|
| TRAINERS | MEMBERS (nullable member_id) |
| TRAINER_SPECIALTIES | TRAINERS |
| TRAINER_QUALIFICATIONS | TRAINERS, DOCUMENTS (nullable) |
| TRAINER_EXPERIENCES | TRAINERS |
| TRAINER_CERTIFICATIONS | TRAINERS, DOCUMENTS (nullable) |
| PROGRAM_TRAINERS | TRAINING_PROGRAMS, TRAINERS |
| TRAINING_SESSIONS | TRAINING_PROGRAMS |
| SESSION_TRAINERS | TRAINING_SESSIONS, TRAINERS |
| TRAINEES | MEMBERS (nullable unique member_id) |
| ENROLLMENTS | TRAINING_PROGRAMS, TRAINEES |
| TRAINEE_IMPORT_BATCHES | USER_ACCOUNTS (uploader) |
| TRAINEE_IMPORT_ROWS | TRAINEE_IMPORT_BATCHES, TRAINEES (nullable match) |
| ATTENDANCE | TRAINING_SESSIONS, TRAINEES, USER_ACCOUNTS (recorder) |
| ATTENDANCE_CORRECTION_LOG | ATTENDANCE, USER_ACCOUNTS (corrector) |
| TRAINEE_PERFORMANCE_EVALUATIONS | TRAINEES, TRAINING_PROGRAMS, TRAINING_SESSIONS (nullable), USER_ACCOUNTS (evaluator) |
| TRAINEE_PERFORMANCE_SCORES | TRAINEE_PERFORMANCE_EVALUATIONS, PERFORMANCE_EVALUATION_CRITERIA |

## 5. Constraints and indexes to implement after field closure

- UNIQUE(TRAINERS.member_id) WHERE member_id IS NOT NULL, if one internal trainer profile per member is the approved rule.
- UNIQUE(TRAINEES.member_id) WHERE member_id IS NOT NULL.
- UNIQUE(ENROLLMENTS.program_id, ENROLLMENTS.trainee_id).
- UNIQUE(ATTENDANCE.session_id, ATTENDANCE.trainee_id).
- Composite integrity rule or trusted transaction validation proving attendance.session.program_id equals enrollment.program_id for the same trainee.
- Validate session start/end order and program date/capacity constraints after exact date/time semantics are confirmed.
- Unique trainer/program and trainer/session associations if duplicates are not meaningful; confirm before finalizing.
- Import row uniqueness by (batch_id, row_number); idempotency/deduplication keys must be explicit.
- Score uniqueness by (evaluation_id, criterion_id) unless multiple attempts are an approved concept.
- FK indexes; active/status/date indexes based on dashboards and query plans.
- Historical enrollment, attendance, evaluation, and correction records use RESTRICT/archive/correction; no hard delete.

## 6. Unresolved physical details — do not guess

1. Exact PostgreSQL types/nullability/defaults for every column, especially `contact_data`, `raw_data`, `period`, `source_file`, and score fields.
2. Exact program_type values, program status lifecycle, and whether capacity/target_count are nullable and their numeric constraints.
3. Exact category vocabularies for trainers and trainees and whether both share a controlled lookup.
4. Exact trainer status lifecycle and uniqueness of member-linked trainer profiles.
5. Exact date representation for trainer experience `period` and certification `date`.
6. Exact enrollment states and transition edges (the project record says there are six approved literal states, but the exact six labels must be sourced from the approved decision artifact before DDL).
7. Exact import batch/row statuses, duplicate matching algorithm, allowed source file formats/size, and import commit/retry behavior.
8. Exact attendance statuses, who can initially record attendance, and correction transaction workflow.
9. Exact evaluator FK mapping: source logical field `evaluator` must map to `user_accounts.id`, but final physical column naming needs confirmation.
10. Exact evaluation `type` values, score scale/range, and distinction between session evaluation and final evaluation.
11. Whether performance criteria have global or program-specific scope and whether score notes are private.
12. Audit fields, actor nullability, retention, archive, and immutability behavior per table.
13. Exact FK ON DELETE behavior and RLS scope for external trainee data and sensitive evaluation notes.
14. Confirm how survey feedback references a program/session without creating duplicate survey/evaluation tables.

## 7. Required executable tests

- External trainee creates no IAM account and cannot authenticate.
- Nullable member linkage and uniqueness behave correctly.
- Internal/external trainer linkage rules.
- Program audience and delivery mode validation; session mode independent.
- One enrollment per trainee/program and approved six-state lifecycle.
- Attendance unique per session/trainee and requires same-program enrollment.
- Unauthorized attendance correction denied; Super Admin correction requires reason and logs before/after.
- Bulk import duplicate detection, row-level error reporting, retry/idempotency, and no partial invalid commit.
- Session/final evaluation separation, evaluator identity derivation, score bounds/uniqueness, private notes access boundaries.
- RLS positive/negative cases for Super Admin, System Admin, Deputy Admin, Member, trainer, and external trainee/public visitor.
- Document evidence links obey central document authorization.

## 8. Readiness

Training Management is **NOT READY for DDL**. The approved 18-entity inventory and source core fields are recovered. Exact enrollment states, physical types/nullability/defaults, actor mapping, validation rules, trusted workflows, RLS, and tests must be completed before migration generation. This dictionary does not authorize live Supabase changes.
