\set ON_ERROR_STOP on
DO $$
DECLARE
  n bigint;
BEGIN
  SELECT count(*) INTO n FROM pg_class c JOIN pg_namespace s ON s.oid=c.relnamespace
  WHERE s.nspname='trhub' AND c.relkind='r';
  IF n <> 13 THEN RAISE EXCEPTION 'Expected 13 tables, got %', n; END IF;

  SELECT count(*) INTO n FROM pg_constraint c JOIN pg_class t ON t.oid=c.conrelid
  JOIN pg_namespace s ON s.oid=t.relnamespace WHERE s.nspname='trhub';
  IF n <> 69 THEN RAISE EXCEPTION 'Expected 69 constraints, got %', n; END IF;

  SELECT count(*) INTO n FROM pg_index i JOIN pg_class t ON t.oid=i.indrelid
  JOIN pg_namespace s ON s.oid=t.relnamespace
  WHERE s.nspname='trhub'
    AND NOT EXISTS (SELECT 1 FROM pg_constraint c WHERE c.conindid=i.indexrelid);
  IF n <> 35 THEN RAISE EXCEPTION 'Expected 35 non-constraint indexes, got %', n; END IF;

  SELECT count(*) INTO n FROM pg_proc p JOIN pg_namespace s ON s.oid=p.pronamespace
  WHERE s.nspname='trhub' AND p.prokind='f';
  IF n <> 3 THEN RAISE EXCEPTION 'Expected 3 functions, got %', n; END IF;

  SELECT count(*) INTO n FROM pg_trigger g JOIN pg_class t ON t.oid=g.tgrelid
  JOIN pg_namespace s ON s.oid=t.relnamespace
  WHERE s.nspname='trhub' AND NOT g.tgisinternal;
  IF n <> 6 THEN RAISE EXCEPTION 'Expected 6 user triggers, got %', n; END IF;

  SELECT count(*) INTO n FROM pg_class t JOIN pg_namespace s ON s.oid=t.relnamespace
  WHERE s.nspname='trhub' AND t.relkind='r' AND t.relrowsecurity;
  IF n <> 13 THEN RAISE EXCEPTION 'Expected RLS enabled on 13 tables, got %', n; END IF;

  SELECT count(*) INTO n FROM pg_policy p JOIN pg_class t ON t.oid=p.polrelid
  JOIN pg_namespace s ON s.oid=t.relnamespace WHERE s.nspname='trhub';
  IF n <> 0 THEN RAISE EXCEPTION 'Expected zero RLS policies, got %', n; END IF;

  IF has_schema_privilege('anon','trhub','USAGE') OR has_schema_privilege('authenticated','trhub','USAGE')
     OR has_schema_privilege('service_role','trhub','USAGE') THEN
    RAISE EXCEPTION 'An API role unexpectedly has trhub schema USAGE';
  END IF;

  IF has_table_privilege('anon','trhub.members','SELECT')
     OR has_table_privilege('authenticated','trhub.members','SELECT')
     OR has_table_privilege('service_role','trhub.members','SELECT') THEN
    RAISE EXCEPTION 'An API role unexpectedly has table SELECT';
  END IF;
END $$;
SELECT 'CATALOG_ASSERTIONS_PASS' AS result;
