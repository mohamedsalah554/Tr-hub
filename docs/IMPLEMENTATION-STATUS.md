# Implementation Status

## Current increment — Organizational position overlap correction
- Inspected the live `trhub.member_positions` constraints and recorded migrations.
- Found that the existing exclusion constraint blocks a member from holding any two distinct positions over overlapping dates.
- Added migration `20261208000100_tr_hub_0011_allow_multiple_distinct_positions_per_member.sql` to scope overlap prevention to the same member and same position.
- The existing leadership-position single-holder trigger from migration 0006 remains in place.
- Applied to the live Supabase project as migration version `20261208070805` (`tr_hub_0011_allow_multiple_distinct_positions_per_member`).
- Verified migration history and confirmed the new exclusion constraint is present on `trhub.member_positions`.
- Ran transactional live-database smoke tests: concurrent distinct positions accepted; multiple committee members accepted; duplicate overlapping same-position assignment rejected; second concurrent leadership holder rejected; a new term after a completed term accepted.
- Test fixtures were rolled back; verified zero test members and assignments remain.
- Added reusable SQL test script at `supabase/tests/organizational-position-overlap.test.sql`.
- Checked existing rows before applying: no duplicate overlapping assignments for the same member and position were found.
- Repository migration filename is aligned with the applied Supabase version.
- Added shared contracts for organizational positions and database/application member-status mapping.
- CI run 29 passed: unit tests, typecheck, and production build.

## Previous increment — Member profile validation
- Added shared validation for member full name, optional member code, phone fields, membership reference, and ISO calendar join date.
- Added normalization that trims text fields and converts empty optional fields to null.
- Added unit tests for valid/invalid names, optional field limits, valid/impossible dates, normalization, and invalid-input rejection.
- Validation is a domain/UI safeguard only. The trusted server must repeat all checks and enforce authorization.

## Verified boundaries
- Member administration remains a mock-data preview in the web app.
- No Supabase connection, live member CRUD, Auth user provisioning, or member-account linking was added.
- No database migration, grant, RLS policy, Auth setting, account, or production data was changed.

## Next implementation sequence
1. Review member fields and organizational positions against the approved detailed data model.
2. Define server-side member APIs and authorization tests.
3. Implement protected backend operations only after RLS and server-side authorization are ready.
4. Connect the preview UI to those protected APIs and add integration tests.
