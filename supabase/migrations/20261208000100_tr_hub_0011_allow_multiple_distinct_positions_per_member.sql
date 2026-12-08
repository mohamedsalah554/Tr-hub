-- TR Hub migration 0011: allow distinct concurrent positions per member.
-- Preserve the rule that the same member cannot hold the same position
-- in overlapping periods, while allowing multiple different positions.
--
-- Leadership-position single-holder enforcement remains in
-- trhub.enforce_position_holder_limit() (migration 0006).

ALTER TABLE trhub.member_positions
  DROP CONSTRAINT IF EXISTS member_positions_member_id_daterange_excl;

ALTER TABLE trhub.member_positions
  ADD CONSTRAINT member_positions_member_position_daterange_excl
  EXCLUDE USING gist (
    member_id WITH =,
    position_id WITH =,
    daterange(
      start_date,
      COALESCE(end_date + 1, 'infinity'::date),
      '[)'
    ) WITH &&
  );

COMMENT ON CONSTRAINT member_positions_member_position_daterange_excl
  ON trhub.member_positions IS
  'Prevents overlapping duplicate assignments of the same position to the same member; distinct positions may overlap.';
