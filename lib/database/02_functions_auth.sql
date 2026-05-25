-- Auth: auth.users -> public.users + profil RPC

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.users (id, email, full_name, phone, password_hash)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', ''),
    COALESCE(NEW.raw_user_meta_data ->> 'phone', ''),
    ''
  )
  ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    full_name = COALESCE(NULLIF(EXCLUDED.full_name, ''), public.users.full_name),
    phone = COALESCE(NULLIF(EXCLUDED.phone, ''), public.users.phone);

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_auth_user();

-- Mevcut auth kullanicilari icin profil olustur (tek seferlik)
INSERT INTO public.users (id, email, full_name, phone, password_hash)
SELECT
  u.id,
  u.email,
  COALESCE(u.raw_user_meta_data ->> 'full_name', ''),
  COALESCE(u.raw_user_meta_data ->> 'phone', ''),
  ''
FROM auth.users u
WHERE NOT EXISTS (SELECT 1 FROM public.users p WHERE p.id = u.id)
ON CONFLICT (id) DO NOTHING;

CREATE OR REPLACE FUNCTION public.get_user_profile_for_auth()
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  uid uuid;
  row public.users;
BEGIN
  uid := auth.uid();
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  SELECT * INTO row FROM public.users WHERE id = uid;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  RETURN json_build_object(
    'id', row.id,
    'email', row.email,
    'full_name', row.full_name,
    'phone', row.phone,
    'is_admin', row.is_admin,
    'balance', row.balance,
    'created_at', row.created_at
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.update_user_profile(
  p_user_id uuid,
  p_full_name text DEFAULT NULL,
  p_phone text DEFAULT NULL
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  row public.users;
BEGIN
  IF auth.uid() IS DISTINCT FROM p_user_id THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  UPDATE public.users
  SET
    full_name = COALESCE(NULLIF(trim(p_full_name), ''), full_name),
    phone = COALESCE(NULLIF(trim(p_phone), ''), phone)
  WHERE id = p_user_id
  RETURNING * INTO row;

  RETURN json_build_object(
    'id', row.id,
    'email', row.email,
    'full_name', row.full_name,
    'phone', row.phone,
    'is_admin', row.is_admin,
    'created_at', row.created_at
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.is_admin(p_user_id uuid DEFAULT NULL)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (SELECT is_admin FROM public.users WHERE id = COALESCE(p_user_id, auth.uid())),
    false
  );
$$;

GRANT EXECUTE ON FUNCTION public.get_user_profile_for_auth() TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_user_profile(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin(uuid) TO authenticated;
