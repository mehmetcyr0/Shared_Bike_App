-- IBAN ile bakiye yukleme talepleri

CREATE OR REPLACE FUNCTION public.create_topup_request(
  p_amount numeric,
  p_reference_code text,
  p_bank_name text DEFAULT NULL,
  p_note text DEFAULT NULL
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  uid uuid;
  settings public.app_settings;
  req public.topup_requests;
BEGIN
  uid := auth.uid();
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  IF p_amount <= 0 THEN
    RAISE EXCEPTION 'Gecersiz tutar';
  END IF;

  SELECT * INTO settings FROM public.app_settings LIMIT 1;
  IF p_amount < COALESCE(settings.min_topup, 10)
     OR p_amount > COALESCE(settings.max_topup, 500) THEN
    RAISE EXCEPTION 'Tutar limit disinda';
  END IF;

  INSERT INTO public.topup_requests (
    user_id, amount, reference_code, bank_name, note, status
  ) VALUES (
    uid, p_amount, trim(p_reference_code), p_bank_name, p_note, 'pending'
  )
  RETURNING * INTO req;

  RETURN json_build_object(
    'id', req.id,
    'user_id', req.user_id,
    'amount', req.amount,
    'reference_code', req.reference_code,
    'status', req.status,
    'bank_name', req.bank_name,
    'note', req.note,
    'created_at', req.created_at
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.list_my_topup_requests()
RETURNS json
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  uid uuid;
BEGIN
  uid := auth.uid();
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Oturum gerekli';
  END IF;

  RETURN COALESCE(
    (
      SELECT json_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT *
        FROM public.topup_requests
        WHERE user_id = uid
        ORDER BY created_at DESC
        LIMIT 50
      ) t
    ),
    '[]'::json
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.cancel_my_topup_request(p_request_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.topup_requests
  SET status = 'cancelled', reviewed_at = now()
  WHERE id = p_request_id
    AND user_id = auth.uid()
    AND status = 'pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Talep bulunamadi veya iptal edilemez';
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.approve_topup_request(
  p_request_id uuid,
  p_admin_id uuid DEFAULT NULL
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  req public.topup_requests;
  admin_id uuid;
  new_bal numeric;
BEGIN
  admin_id := COALESCE(p_admin_id, auth.uid());
  IF NOT public.is_admin(admin_id) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  SELECT * INTO req
  FROM public.topup_requests
  WHERE id = p_request_id AND status = 'pending'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bekleyen talep bulunamadi';
  END IF;

  new_bal := public.execute_topup(req.user_id, req.amount);

  UPDATE public.topup_requests
  SET
    status = 'approved',
    reviewed_by = admin_id,
    reviewed_at = now()
  WHERE id = p_request_id;

  RETURN json_build_object(
    'request_id', p_request_id,
    'new_balance', new_bal,
    'status', 'approved'
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.reject_topup_request(
  p_request_id uuid,
  p_admin_id uuid DEFAULT NULL,
  p_reason text DEFAULT NULL
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  admin_id uuid;
BEGIN
  admin_id := COALESCE(p_admin_id, auth.uid());
  IF NOT public.is_admin(admin_id) THEN
    RAISE EXCEPTION 'Yetkisiz';
  END IF;

  UPDATE public.topup_requests
  SET
    status = 'rejected',
    rejection_reason = p_reason,
    reviewed_by = admin_id,
    reviewed_at = now()
  WHERE id = p_request_id AND status = 'pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bekleyen talep bulunamadi';
  END IF;

  RETURN json_build_object('request_id', p_request_id, 'status', 'rejected');
END;
$$;

GRANT EXECUTE ON FUNCTION public.create_topup_request(numeric, text, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.list_my_topup_requests() TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_my_topup_request(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_topup_request(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_topup_request(uuid, uuid, text) TO authenticated;
