-- EspTalk: stop a signed-in user from giving themselves Pro.
-- Run once in the Supabase SQL editor for project ljichtaunpiulzjpftoc.
-- Only the Stripe webhook (service role key) may set or change profiles.is_pro.
-- Safe to run more than once.

CREATE OR REPLACE FUNCTION public.guard_profiles_is_pro()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF coalesce(auth.role(), '') = 'service_role' OR current_user IN ('postgres', 'supabase_admin', 'service_role') THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    NEW.is_pro := false;
  ELSIF NEW.is_pro IS DISTINCT FROM OLD.is_pro THEN
    NEW.is_pro := OLD.is_pro;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS guard_profiles_is_pro ON public.profiles;
CREATE TRIGGER guard_profiles_is_pro
  BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.guard_profiles_is_pro();

-- Check what users can do on profiles today (read only):
SELECT policyname, cmd, roles, qual, with_check
FROM pg_policies WHERE schemaname = 'public' AND tablename = 'profiles';
SELECT relrowsecurity AS rls_on FROM pg_class WHERE oid = 'public.profiles'::regclass;
