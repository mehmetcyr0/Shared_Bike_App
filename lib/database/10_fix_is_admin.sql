-- Hizli duzeltme: is_admin() eksik (42883) veya is not unique (42725)
-- Supabase SQL Editor'da calistirin. Tam paket icin: 12_mobile_fix_bundle.sql
--
-- NOT: is_admin(uuid) DROP edilmez — RLS politikalarina bagli.
-- Sadece argumansiz cift overload silinir; uuid surumu CREATE OR REPLACE ile guncellenir.

DROP FUNCTION IF EXISTS public.is_admin();

CREATE OR REPLACE FUNCTION public.is_admin(p_user_id uuid DEFAULT NULL)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (SELECT u.is_admin FROM public.users u
     WHERE u.id = COALESCE(p_user_id, auth.uid())),
    false
  );
$$;

GRANT EXECUTE ON FUNCTION public.is_admin(uuid) TO authenticated;
