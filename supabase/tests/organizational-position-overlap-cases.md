# Organizational position overlap test cases

These are acceptance cases for migration 0011 and the existing single-holder trigger from migration 0006. Run only in an isolated test database with disposable fixture rows; do not use production member data.

## Expected to succeed
1. One member has overlapping assignments to two different positions (for example, committee chair and governorate coordinator).
2. Two different members hold the `committee_member` position during overlapping periods.
3. One member has two non-overlapping historical assignments to the same position.
4. A leadership position is assigned to a new member after the previous holder's end date.
5. Adjacent assignments where the next start date is the day after the previous end date.

## Expected to fail
1. The same member receives the same position twice with overlapping date ranges.
2. Two different members receive the same leadership position with overlapping date ranges.
3. The same member receives the same position twice with identical dates.
4. Updating an assignment so that it overlaps a second assignment for the same member and position.
5. Updating a leadership assignment so that it overlaps another holder's assignment.

## Invariants to verify
- Different positions may overlap for one member.
- The same position cannot overlap for the same member.
- Each leadership position has at most one holder at a time.
- `committee_member` may have multiple holders.
- Ended assignments remain in history; they are not deleted automatically.
- All test inserts/updates are rolled back after each case.

## Safety
Migration 0011 is a repository migration only until separately reviewed and applied. Do not enable Data API grants or RLS policies as part of these tests.
