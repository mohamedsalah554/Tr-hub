-- Transactional smoke tests for migration 0011 and migration 0006 trigger.
-- Uses disposable UUID fixtures and rolls back all inserted rows.
-- Run only against a controlled test database or in a reviewed SQL session.

BEGIN;

DO $test$
DECLARE
  m1 uuid := gen_random_uuid();
  m2 uuid := gen_random_uuid();
  chair uuid;
  coordinator uuid;
  member_position uuid;
BEGIN
  SELECT id INTO chair FROM trhub.organizational_positions WHERE position_key = 'committee_chair';
  SELECT id INTO coordinator FROM trhub.organizational_positions WHERE position_key = 'governorate_coordinator';
  SELECT id INTO member_position FROM trhub.organizational_positions WHERE position_key = 'committee_member';

  IF chair IS NULL OR coordinator IS NULL OR member_position IS NULL THEN
    RAISE EXCEPTION 'Required organizational position seed rows are missing';
  END IF;

  INSERT INTO trhub.members (id, full_name) VALUES
    (m1, 'TR Hub temporary position test member 1'),
    (m2, 'TR Hub temporary position test member 2');

  -- Allowed: same member holds two distinct positions concurrently.
  INSERT INTO trhub.member_positions (member_id, position_id, start_date)
    VALUES (m1, chair, DATE '2026-01-01');
  INSERT INTO trhub.member_positions (member_id, position_id, start_date)
    VALUES (m1, coordinator, DATE '2026-01-01');

  -- Allowed: committee_member has multiple concurrent holders.
  INSERT INTO trhub.member_positions (member_id, position_id, start_date, end_date)
    VALUES (m1, member_position, DATE '2026-01-01', DATE '2026-12-31');
  INSERT INTO trhub.member_positions (member_id, position_id, start_date)
    VALUES (m2, member_position, DATE '2026-01-01');

  -- Rejected: same member and same position overlap.
  BEGIN
    INSERT INTO trhub.member_positions (member_id, position_id, start_date, end_date)
      VALUES (m1, member_position, DATE '2026-02-01', DATE '2026-03-01');
    RAISE EXCEPTION 'Expected duplicate overlapping assignment to be rejected';
  EXCEPTION WHEN exclusion_violation THEN
    NULL;
  END;

  -- Rejected: a leadership position has a second concurrent holder.
  BEGIN
    INSERT INTO trhub.member_positions (member_id, position_id, start_date)
      VALUES (m2, chair, DATE '2026-01-15');
    RAISE EXCEPTION 'Expected second concurrent leadership holder to be rejected';
  EXCEPTION WHEN exclusion_violation THEN
    NULL;
  END;

  -- Allowed: same member receives same position again after prior term ends.
  INSERT INTO trhub.member_positions (member_id, position_id, start_date, end_date)
    VALUES (m1, member_position, DATE '2027-01-01', DATE '2027-01-31');

  RAISE NOTICE 'PASS: all organizational position overlap tests passed';
END
$test$;

ROLLBACK;
