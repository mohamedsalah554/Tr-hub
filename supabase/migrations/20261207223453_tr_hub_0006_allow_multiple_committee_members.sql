ALTER TABLE trhub.member_positions
  DROP CONSTRAINT member_positions_position_id_daterange_excl;

CREATE OR REPLACE FUNCTION trhub.enforce_position_holder_limit()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_position_key text;
BEGIN
  SELECT op.position_key
    INTO v_position_key
  FROM trhub.organizational_positions AS op
  WHERE op.id = NEW.position_id
  FOR UPDATE;

  IF v_position_key IS DISTINCT FROM 'committee_member'
     AND EXISTS (
       SELECT 1
       FROM trhub.member_positions AS mp
       WHERE mp.position_id = NEW.position_id
         AND mp.id <> NEW.id
         AND daterange(
               mp.start_date,
               COALESCE(mp.end_date + 1, 'infinity'::date),
               '[)'
             )
             &&
             daterange(
               NEW.start_date,
               COALESCE(NEW.end_date + 1, 'infinity'::date),
               '[)'
             )
     )
  THEN
    RAISE EXCEPTION 'This organizational position already has a holder during the requested period'
      USING ERRCODE = '23P01';
  END IF;

  RETURN NEW;
END;
$function$;

CREATE TRIGGER member_positions_holder_limit
BEFORE INSERT OR UPDATE OF member_id, position_id, start_date, end_date
ON trhub.member_positions
FOR EACH ROW
EXECUTE FUNCTION trhub.enforce_position_holder_limit();
