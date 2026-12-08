\set ON_ERROR_STOP on
DO $$
DECLARE
  m1 uuid := gen_random_uuid();
  m2 uuid := gen_random_uuid();
  pos uuid := gen_random_uuid();
  pos_exclusion uuid := gen_random_uuid();
  audit_id bigint;
  old_updated timestamptz := '2000-01-01 00:00:00+00';
BEGIN
  INSERT INTO trhub.members(id,full_name,updated_at) VALUES
    (m1,'Baseline Test Member One',old_updated),
    (m2,'Baseline Test Member Two',old_updated);

  INSERT INTO trhub.organizational_positions(id,position_key,title)
  VALUES(pos,'single_holder_test','Single Holder Test');

  INSERT INTO trhub.member_positions(member_id,position_id,start_date)
  VALUES(m1,pos,'2026-01-01');

  -- The single-holder trigger must reject a second member for the same position.
  BEGIN
    INSERT INTO trhub.member_positions(member_id,position_id,start_date)
    VALUES(m2,pos,'2026-01-01');
    RAISE EXCEPTION 'Single-holder trigger failed to reject a second holder';
  EXCEPTION WHEN SQLSTATE '23P01' THEN NULL;
  WHEN raise_exception THEN
    IF SQLERRM = 'Single-holder trigger failed to reject a second holder' THEN RAISE; END IF;
  END;

  -- The exclusion constraint must reject overlapping periods for the same member/position.
  BEGIN
    INSERT INTO trhub.organizational_positions(id,position_key,title)
  VALUES(pos_exclusion,'committee_member','Committee Member Test');
  INSERT INTO trhub.member_positions(member_id,position_id,start_date)
    VALUES(m1,pos_exclusion,'2026-01-01');
  INSERT INTO trhub.member_positions(member_id,position_id,start_date)
    VALUES(m1,pos_exclusion,'2026-02-01');
    RAISE EXCEPTION 'Date exclusion constraint failed to reject overlap';
  EXCEPTION WHEN exclusion_violation THEN NULL;
  END;

  UPDATE trhub.members SET updated_at=old_updated WHERE id=m1;
  IF (SELECT updated_at FROM trhub.members WHERE id=m1) <= old_updated THEN
    RAISE EXCEPTION 'updated_at trigger did not set a fresh timestamp';
  END IF;

  INSERT INTO trhub.audit_log(action,module_key,entity_type)
  VALUES('baseline-test','test','baseline') RETURNING id INTO audit_id;

  BEGIN
    UPDATE trhub.audit_log SET action='tampered' WHERE id=audit_id;
    RAISE EXCEPTION 'Audit immutability trigger failed to reject UPDATE';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM = 'Audit immutability trigger failed to reject UPDATE' THEN RAISE; END IF;
  END;

  BEGIN
    DELETE FROM trhub.audit_log WHERE id=audit_id;
    RAISE EXCEPTION 'Audit immutability trigger failed to reject DELETE';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM = 'Audit immutability trigger failed to reject DELETE' THEN RAISE; END IF;
  END;
END $$;
SELECT 'BEHAVIOR_ASSERTIONS_PASS' AS result;
