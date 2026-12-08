-- TR Hub project-owned schema baseline snapshot
-- Captured from live PostgreSQL catalogs on 2026-12-08.
-- NOT a historical reconstruction of migrations 0002-0010.
-- DO NOT apply to the existing live project or run through Supabase migrations.
-- Intended for clean-room local rebuild verification only.
-- Supabase-managed schemas/data and production records are intentionally excluded.

BEGIN;

CREATE SCHEMA IF NOT EXISTS extensions;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS citext WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA extensions;

CREATE SCHEMA IF NOT EXISTS trhub;
ALTER SCHEMA trhub OWNER TO postgres;
REVOKE ALL ON SCHEMA trhub FROM PUBLIC, anon, authenticated, service_role;

SET LOCAL search_path = extensions, pg_catalog, public;

CREATE TABLE trhub.audit_log (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  actor_user_id uuid,
  action text NOT NULL,
  module_key text NOT NULL,
  entity_type text NOT NULL,
  entity_id text,
  old_values jsonb,
  new_values jsonb,
  occurred_at timestamp with time zone DEFAULT now() NOT NULL,
  request_id text,
  ip_fingerprint text,
  user_agent_summary text,
  outcome text DEFAULT 'Success'::text NOT NULL
);

CREATE TABLE trhub.login_attempts (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  username_normalized text NOT NULL,
  attempted_at timestamp with time zone DEFAULT now() NOT NULL,
  outcome text NOT NULL,
  failure_reason_code text,
  ip_fingerprint text,
  user_agent_summary text
);

CREATE TABLE trhub.member_positions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  member_id uuid NOT NULL,
  position_id uuid NOT NULL,
  start_date date NOT NULL,
  end_date date,
  assigned_by uuid,
  assignment_note text,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE trhub.members (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  member_code text,
  full_name text NOT NULL,
  phone_primary text,
  phone_secondary text,
  membership_reference text,
  joined_at date,
  status text DEFAULT 'Active'::text NOT NULL,
  notes text,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  created_by uuid,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid,
  archived_at timestamp with time zone,
  archived_by uuid
);

CREATE TABLE trhub.organizational_positions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  position_key text NOT NULL,
  title text NOT NULL,
  description text,
  is_active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  created_by uuid,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid
);

CREATE TABLE trhub.password_reset_log (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  performed_by uuid,
  reset_method text NOT NULL,
  outcome text NOT NULL,
  occurred_at timestamp with time zone DEFAULT now() NOT NULL,
  technical_reference text
);

CREATE TABLE trhub.permissions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  permission_key text NOT NULL,
  module_key text NOT NULL,
  description text NOT NULL,
  is_sensitive boolean DEFAULT false NOT NULL,
  is_active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE trhub.role_permissions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  role_id uuid NOT NULL,
  permission_id uuid NOT NULL,
  granted_at timestamp with time zone DEFAULT now() NOT NULL,
  granted_by uuid
);

CREATE TABLE trhub.system_roles (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  role_key text NOT NULL,
  role_name text NOT NULL,
  description text,
  is_system_role boolean DEFAULT false NOT NULL,
  is_active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  created_by uuid,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid
);

CREATE TABLE trhub.user_accounts (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  member_id uuid NOT NULL,
  username extensions.citext NOT NULL,
  display_name text,
  auth_provider text DEFAULT 'pending'::text NOT NULL,
  auth_subject text,
  account_status text DEFAULT 'Pending'::text NOT NULL,
  must_change_password boolean DEFAULT true NOT NULL,
  last_login_at timestamp with time zone,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  created_by uuid,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid,
  archived_at timestamp with time zone,
  archived_by uuid
);

CREATE TABLE trhub.user_permissions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  permission_id uuid NOT NULL,
  granted_at timestamp with time zone DEFAULT now() NOT NULL,
  granted_by uuid NOT NULL,
  revoked_at timestamp with time zone,
  revoked_by uuid,
  revocation_reason text
);

CREATE TABLE trhub.user_roles (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  role_id uuid NOT NULL,
  assigned_at timestamp with time zone DEFAULT now() NOT NULL,
  assigned_by uuid,
  revoked_at timestamp with time zone,
  revoked_by uuid,
  revocation_reason text
);

CREATE TABLE trhub.user_sessions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  provider_session_ref text,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  last_seen_at timestamp with time zone,
  expires_at timestamp with time zone NOT NULL,
  revoked_at timestamp with time zone,
  revoked_by uuid,
  device_summary text,
  ip_fingerprint text
);


ALTER TABLE trhub.audit_log ADD CONSTRAINT audit_log_outcome_check CHECK (outcome = ANY (ARRAY['Success'::text, 'Denied'::text, 'Failed'::text]));

ALTER TABLE trhub.audit_log ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id);

ALTER TABLE trhub.login_attempts ADD CONSTRAINT login_attempts_outcome_check CHECK (outcome = ANY (ARRAY['Success'::text, 'Failure'::text, 'Throttled'::text, 'Blocked'::text]));

ALTER TABLE trhub.login_attempts ADD CONSTRAINT login_attempts_pkey PRIMARY KEY (id);


ALTER TABLE trhub.member_positions ADD CONSTRAINT member_positions_check CHECK (end_date IS NULL OR end_date >= start_date);


ALTER TABLE trhub.member_positions ADD CONSTRAINT member_positions_member_position_daterange_excl EXCLUDE USING gist (member_id WITH =, position_id WITH =, daterange(start_date, COALESCE(end_date + 1, 'infinity'::date), '[)'::text) WITH &&);

ALTER TABLE trhub.member_positions ADD CONSTRAINT member_positions_pkey PRIMARY KEY (id);



ALTER TABLE trhub.members ADD CONSTRAINT members_check CHECK (status <> 'Archived'::text OR archived_at IS NOT NULL);


ALTER TABLE trhub.members ADD CONSTRAINT members_full_name_check CHECK (length(TRIM(BOTH FROM full_name)) > 0);

ALTER TABLE trhub.members ADD CONSTRAINT members_member_code_key UNIQUE (member_code);

ALTER TABLE trhub.members ADD CONSTRAINT members_pkey PRIMARY KEY (id);

ALTER TABLE trhub.members ADD CONSTRAINT members_status_check CHECK (status = ANY (ARRAY['Active'::text, 'Inactive'::text, 'Suspended'::text, 'Archived'::text]));



ALTER TABLE trhub.organizational_positions ADD CONSTRAINT organizational_positions_pkey PRIMARY KEY (id);

ALTER TABLE trhub.organizational_positions ADD CONSTRAINT organizational_positions_position_key_key UNIQUE (position_key);


ALTER TABLE trhub.password_reset_log ADD CONSTRAINT password_reset_log_outcome_check CHECK (outcome = ANY (ARRAY['Requested'::text, 'Completed'::text, 'Failed'::text, 'Expired'::text]));


ALTER TABLE trhub.password_reset_log ADD CONSTRAINT password_reset_log_pkey PRIMARY KEY (id);

ALTER TABLE trhub.password_reset_log ADD CONSTRAINT password_reset_log_reset_method_check CHECK (reset_method = ANY (ARRAY['Admin_Reset'::text, 'Self_Service'::text, 'Recovery_Flow'::text]));


ALTER TABLE trhub.permissions ADD CONSTRAINT permissions_permission_key_key UNIQUE (permission_key);

ALTER TABLE trhub.permissions ADD CONSTRAINT permissions_pkey PRIMARY KEY (id);



ALTER TABLE trhub.role_permissions ADD CONSTRAINT role_permissions_pkey PRIMARY KEY (id);


ALTER TABLE trhub.role_permissions ADD CONSTRAINT role_permissions_role_id_permission_id_key UNIQUE (role_id, permission_id);


ALTER TABLE trhub.system_roles ADD CONSTRAINT system_roles_pkey PRIMARY KEY (id);

ALTER TABLE trhub.system_roles ADD CONSTRAINT system_roles_role_key_key UNIQUE (role_key);


ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_account_status_check CHECK (account_status = ANY (ARRAY['Pending'::text, 'Active'::text, 'Locked'::text, 'Disabled'::text, 'Archived'::text]));


ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_auth_provider_check CHECK (auth_provider = ANY (ARRAY['pending'::text, 'supabase'::text, 'custom'::text]));

ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_auth_subject_key UNIQUE (auth_subject);

ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_check CHECK (auth_provider = 'pending'::text AND auth_subject IS NULL OR (auth_provider = ANY (ARRAY['supabase'::text, 'custom'::text])) AND auth_subject IS NOT NULL);

ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_check1 CHECK (account_status <> 'Archived'::text OR archived_at IS NOT NULL);



ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_member_id_key UNIQUE (member_id);

ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_pkey PRIMARY KEY (id);


ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_username_check CHECK (length(TRIM(BOTH FROM username::text)) >= 3 AND length(TRIM(BOTH FROM username::text)) <= 64);

ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_username_key UNIQUE (username);

ALTER TABLE trhub.user_permissions ADD CONSTRAINT user_permissions_check CHECK (revoked_at IS NULL AND revoked_by IS NULL AND revocation_reason IS NULL OR revoked_at IS NOT NULL AND revoked_by IS NOT NULL AND NULLIF(TRIM(BOTH FROM revocation_reason), ''::text) IS NOT NULL);



ALTER TABLE trhub.user_permissions ADD CONSTRAINT user_permissions_pkey PRIMARY KEY (id);




ALTER TABLE trhub.user_roles ADD CONSTRAINT user_roles_check CHECK (revoked_at IS NULL AND revoked_by IS NULL AND revocation_reason IS NULL OR revoked_at IS NOT NULL AND revoked_by IS NOT NULL AND NULLIF(TRIM(BOTH FROM revocation_reason), ''::text) IS NOT NULL);

ALTER TABLE trhub.user_roles ADD CONSTRAINT user_roles_pkey PRIMARY KEY (id);




ALTER TABLE trhub.user_sessions ADD CONSTRAINT user_sessions_check CHECK (expires_at > created_at);

ALTER TABLE trhub.user_sessions ADD CONSTRAINT user_sessions_pkey PRIMARY KEY (id);

ALTER TABLE trhub.user_sessions ADD CONSTRAINT user_sessions_provider_session_ref_key UNIQUE (provider_session_ref);



ALTER TABLE trhub.audit_log ADD CONSTRAINT audit_log_actor_user_id_fkey FOREIGN KEY (actor_user_id) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.member_positions ADD CONSTRAINT member_positions_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.member_positions ADD CONSTRAINT member_positions_member_id_fkey FOREIGN KEY (member_id) REFERENCES trhub.members(id) ON DELETE RESTRICT;
ALTER TABLE trhub.member_positions ADD CONSTRAINT member_positions_position_id_fkey FOREIGN KEY (position_id) REFERENCES trhub.organizational_positions(id) ON DELETE RESTRICT;
ALTER TABLE trhub.members ADD CONSTRAINT members_archived_by_fk FOREIGN KEY (archived_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.members ADD CONSTRAINT members_created_by_fk FOREIGN KEY (created_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.members ADD CONSTRAINT members_updated_by_fk FOREIGN KEY (updated_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.organizational_positions ADD CONSTRAINT organizational_positions_created_by_fkey FOREIGN KEY (created_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.organizational_positions ADD CONSTRAINT organizational_positions_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.password_reset_log ADD CONSTRAINT password_reset_log_performed_by_fkey FOREIGN KEY (performed_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.password_reset_log ADD CONSTRAINT password_reset_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.role_permissions ADD CONSTRAINT role_permissions_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.role_permissions ADD CONSTRAINT role_permissions_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES trhub.permissions(id) ON DELETE RESTRICT;
ALTER TABLE trhub.role_permissions ADD CONSTRAINT role_permissions_role_id_fkey FOREIGN KEY (role_id) REFERENCES trhub.system_roles(id) ON DELETE RESTRICT;
ALTER TABLE trhub.system_roles ADD CONSTRAINT system_roles_created_by_fk FOREIGN KEY (created_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.system_roles ADD CONSTRAINT system_roles_updated_by_fk FOREIGN KEY (updated_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_archived_by_fk FOREIGN KEY (archived_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_created_by_fk FOREIGN KEY (created_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_member_id_fkey FOREIGN KEY (member_id) REFERENCES trhub.members(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_accounts ADD CONSTRAINT user_accounts_updated_by_fk FOREIGN KEY (updated_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_permissions ADD CONSTRAINT user_permissions_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_permissions ADD CONSTRAINT user_permissions_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES trhub.permissions(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_permissions ADD CONSTRAINT user_permissions_revoked_by_fkey FOREIGN KEY (revoked_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_permissions ADD CONSTRAINT user_permissions_user_id_fkey FOREIGN KEY (user_id) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_roles ADD CONSTRAINT user_roles_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_roles ADD CONSTRAINT user_roles_revoked_by_fkey FOREIGN KEY (revoked_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_roles ADD CONSTRAINT user_roles_role_id_fkey FOREIGN KEY (role_id) REFERENCES trhub.system_roles(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_roles ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_sessions ADD CONSTRAINT user_sessions_revoked_by_fkey FOREIGN KEY (revoked_by) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;
ALTER TABLE trhub.user_sessions ADD CONSTRAINT user_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES trhub.user_accounts(id) ON DELETE RESTRICT;

CREATE INDEX audit_log_actor_time_idx ON trhub.audit_log USING btree (actor_user_id, occurred_at DESC);

CREATE INDEX audit_log_entity_idx ON trhub.audit_log USING btree (entity_type, entity_id);

CREATE INDEX audit_log_time_idx ON trhub.audit_log USING btree (occurred_at DESC);

CREATE INDEX login_attempts_time_idx ON trhub.login_attempts USING btree (attempted_at DESC);

CREATE INDEX login_attempts_username_time_idx ON trhub.login_attempts USING btree (username_normalized, attempted_at DESC);

CREATE INDEX member_positions_assigned_by_idx ON trhub.member_positions USING btree (assigned_by);

CREATE INDEX member_positions_member_idx ON trhub.member_positions USING btree (member_id);

CREATE INDEX member_positions_position_idx ON trhub.member_positions USING btree (position_id);

CREATE INDEX members_archived_by_idx ON trhub.members USING btree (archived_by);

CREATE INDEX members_created_by_idx ON trhub.members USING btree (created_by);

CREATE INDEX members_name_search_idx ON trhub.members USING gin (to_tsvector('simple'::regconfig, full_name));

CREATE INDEX members_status_idx ON trhub.members USING btree (status);

CREATE INDEX members_updated_by_idx ON trhub.members USING btree (updated_by);

CREATE INDEX organizational_positions_created_by_idx ON trhub.organizational_positions USING btree (created_by);

CREATE INDEX organizational_positions_updated_by_idx ON trhub.organizational_positions USING btree (updated_by);

CREATE INDEX password_reset_log_performed_by_idx ON trhub.password_reset_log USING btree (performed_by);

CREATE INDEX password_reset_log_user_time_idx ON trhub.password_reset_log USING btree (user_id, occurred_at DESC);

CREATE INDEX role_permissions_granted_by_idx ON trhub.role_permissions USING btree (granted_by);

CREATE INDEX role_permissions_permission_id_idx ON trhub.role_permissions USING btree (permission_id);

CREATE INDEX system_roles_created_by_idx ON trhub.system_roles USING btree (created_by);

CREATE INDEX system_roles_updated_by_idx ON trhub.system_roles USING btree (updated_by);

CREATE INDEX user_accounts_archived_by_idx ON trhub.user_accounts USING btree (archived_by);

CREATE INDEX user_accounts_created_by_idx ON trhub.user_accounts USING btree (created_by);

CREATE INDEX user_accounts_status_idx ON trhub.user_accounts USING btree (account_status);

CREATE INDEX user_accounts_updated_by_idx ON trhub.user_accounts USING btree (updated_by);

CREATE INDEX user_permissions_granted_by_idx ON trhub.user_permissions USING btree (granted_by);

CREATE INDEX user_permissions_permission_id_idx ON trhub.user_permissions USING btree (permission_id);

CREATE INDEX user_permissions_revoked_by_idx ON trhub.user_permissions USING btree (revoked_by);

CREATE UNIQUE INDEX user_permissions_one_active_grant_uq ON trhub.user_permissions USING btree (user_id, permission_id) WHERE (revoked_at IS NULL);

CREATE INDEX user_roles_assigned_by_idx ON trhub.user_roles USING btree (assigned_by);

CREATE INDEX user_roles_revoked_by_idx ON trhub.user_roles USING btree (revoked_by);

CREATE INDEX user_roles_role_idx ON trhub.user_roles USING btree (role_id);

CREATE UNIQUE INDEX user_roles_one_active_assignment_uq ON trhub.user_roles USING btree (user_id, role_id) WHERE (revoked_at IS NULL);

CREATE INDEX user_sessions_revoked_by_idx ON trhub.user_sessions USING btree (revoked_by);

CREATE INDEX user_sessions_user_expiry_idx ON trhub.user_sessions USING btree (user_id, expires_at DESC);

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


CREATE OR REPLACE FUNCTION trhub.reject_audit_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  raise exception 'AUDIT_LOG is append-only; UPDATE and DELETE are prohibited';
end;
$function$;


CREATE OR REPLACE FUNCTION trhub.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  new.updated_at := now();
  return new;
end;
$function$;


CREATE TRIGGER audit_log_no_mutation BEFORE DELETE OR UPDATE ON trhub.audit_log FOR EACH ROW EXECUTE FUNCTION trhub.reject_audit_mutation();

CREATE TRIGGER member_positions_holder_limit BEFORE INSERT OR UPDATE OF member_id, position_id, start_date, end_date ON trhub.member_positions FOR EACH ROW EXECUTE FUNCTION trhub.enforce_position_holder_limit();

CREATE TRIGGER members_updated_at BEFORE UPDATE ON trhub.members FOR EACH ROW EXECUTE FUNCTION trhub.set_updated_at();

CREATE TRIGGER organizational_positions_updated_at BEFORE UPDATE ON trhub.organizational_positions FOR EACH ROW EXECUTE FUNCTION trhub.set_updated_at();

CREATE TRIGGER system_roles_updated_at BEFORE UPDATE ON trhub.system_roles FOR EACH ROW EXECUTE FUNCTION trhub.set_updated_at();

CREATE TRIGGER user_accounts_updated_at BEFORE UPDATE ON trhub.user_accounts FOR EACH ROW EXECUTE FUNCTION trhub.set_updated_at();

ALTER TABLE trhub.audit_log ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.login_attempts ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.member_positions ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.members ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.organizational_positions ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.password_reset_log ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.permissions ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.role_permissions ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.system_roles ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.user_accounts ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.user_permissions ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.user_roles ENABLE ROW LEVEL SECURITY;

ALTER TABLE trhub.user_sessions ENABLE ROW LEVEL SECURITY;

-- Preserve the observed fail-closed posture: RLS on all project tables,
-- no policies, and no table/sequence/function grants to API roles.
REVOKE ALL ON ALL TABLES IN SCHEMA trhub FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA trhub FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA trhub FROM PUBLIC, anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA trhub
  REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA trhub
  REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA trhub
  REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon, authenticated, service_role;

COMMIT;
