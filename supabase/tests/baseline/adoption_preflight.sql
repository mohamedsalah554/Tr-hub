\set ON_ERROR_STOP on
-- Read-only validation gate for an already-provisioned trhub schema.
-- This is NOT a migration and must not be placed under supabase/migrations/.
DO $$
DECLARE
  n bigint;
  actual_tables text[];
  expected_tables text[] := ARRAY[
    'audit_log','login_attempts','member_positions','members',
    'organizational_positions','password_reset_log','permissions',
    'role_permissions','system_roles','user_accounts','user_permissions',
    'user_roles','user_sessions'
  ];
BEGIN
  SELECT count(*) INTO n
  FROM pg_class c JOIN pg_namespace s ON s.oid=c.relnamespace
  WHERE s.nspname='trhub' AND c.relkind='r';
  IF n <> 13 THEN RAISE EXCEPTION 'Adoption preflight: expected 13 tables, got %',n; END IF;

  SELECT array_agg(c.relname ORDER BY c.relname) INTO actual_tables
  FROM pg_class c JOIN pg_namespace s ON s.oid=c.relnamespace
  WHERE s.nspname='trhub' AND c.relkind='r';
  IF actual_tables IS DISTINCT FROM expected_tables THEN
    RAISE EXCEPTION 'Adoption preflight: table inventory mismatch. Expected %, got %',expected_tables,actual_tables;
  END IF;

  SELECT count(*) INTO n
  FROM pg_attribute a JOIN pg_class c ON c.oid=a.attrelid
  JOIN pg_namespace s ON s.oid=c.relnamespace
  WHERE s.nspname='trhub' AND c.relkind='r' AND a.attnum>0 AND NOT a.attisdropped;
  IF n <> 122 THEN RAISE EXCEPTION 'Adoption preflight: expected 122 columns, got %',n; END IF;

  SELECT count(*) INTO n
  FROM pg_constraint x JOIN pg_class c ON c.oid=x.conrelid
  JOIN pg_namespace s ON s.oid=c.relnamespace WHERE s.nspname='trhub';
  IF n <> 69 THEN RAISE EXCEPTION 'Adoption preflight: expected 69 constraints, got %',n; END IF;

  SELECT count(*) INTO n
  FROM pg_index i JOIN pg_class c ON c.oid=i.indrelid
  JOIN pg_namespace s ON s.oid=c.relnamespace
  WHERE s.nspname='trhub'
    AND NOT EXISTS (SELECT 1 FROM pg_constraint x WHERE x.conindid=i.indexrelid);
  IF n <> 35 THEN RAISE EXCEPTION 'Adoption preflight: expected 35 non-constraint indexes, got %',n; END IF;

  SELECT count(*) INTO n FROM pg_proc p JOIN pg_namespace s ON s.oid=p.pronamespace
  WHERE s.nspname='trhub' AND p.prokind='f';
  IF n <> 3 THEN RAISE EXCEPTION 'Adoption preflight: expected 3 functions, got %',n; END IF;

  SELECT count(*) INTO n FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid
  JOIN pg_namespace s ON s.oid=c.relnamespace
  WHERE s.nspname='trhub' AND NOT t.tgisinternal;
  IF n <> 6 THEN RAISE EXCEPTION 'Adoption preflight: expected 6 user triggers, got %',n; END IF;

  SELECT count(*) INTO n FROM pg_class c JOIN pg_namespace s ON s.oid=c.relnamespace
  WHERE s.nspname='trhub' AND c.relkind='r' AND c.relrowsecurity;
  IF n <> 13 THEN RAISE EXCEPTION 'Adoption preflight: RLS must be enabled on all 13 tables; got %',n; END IF;

  SELECT count(*) INTO n FROM pg_policy p JOIN pg_class c ON c.oid=p.polrelid
  JOIN pg_namespace s ON s.oid=c.relnamespace WHERE s.nspname='trhub';
  IF n <> 0 THEN RAISE EXCEPTION 'Adoption preflight: expected zero policies, got %',n; END IF;

  SELECT count(*) INTO n
  FROM information_schema.role_table_grants
  WHERE table_schema='trhub' AND grantee IN ('anon','authenticated','service_role');
  IF n <> 0 THEN RAISE EXCEPTION 'Adoption preflight: unexpected API table grants: %',n; END IF;

  IF has_schema_privilege('anon','trhub','USAGE')
     OR has_schema_privilege('authenticated','trhub','USAGE')
     OR has_schema_privilege('service_role','trhub','USAGE') THEN
    RAISE EXCEPTION 'Adoption preflight: API role has trhub schema USAGE';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_extension e JOIN pg_namespace n ON n.oid=e.extnamespace WHERE e.extname='pgcrypto' AND n.nspname='extensions')
     OR NOT EXISTS (SELECT 1 FROM pg_extension e JOIN pg_namespace n ON n.oid=e.extnamespace WHERE e.extname='citext' AND n.nspname='extensions')
     OR NOT EXISTS (SELECT 1 FROM pg_extension e JOIN pg_namespace n ON n.oid=e.extnamespace WHERE e.extname='btree_gist' AND n.nspname='extensions') THEN
    RAISE EXCEPTION 'Adoption preflight: required extensions missing or installed outside extensions schema';
  END IF;
END $$;
SELECT 'ADOPTION_PREFLIGHT_PASS' AS result;
