-- TR Hub migration 0002: lock down the public event-trigger helper.
-- This function is an internal event-trigger handler, not an API endpoint.
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.rls_auto_enable() FROM anon, authenticated;

-- Keep TR Hub's application schema private until its auth adapter and
-- least-privilege RLS policies have been implemented and tested.
REVOKE ALL ON SCHEMA trhub FROM PUBLIC;
REVOKE ALL ON SCHEMA trhub FROM anon, authenticated;

COMMENT ON SCHEMA trhub IS
'TR Hub internal application schema. Keep private until approved API grants and RLS policies are deployed.';
