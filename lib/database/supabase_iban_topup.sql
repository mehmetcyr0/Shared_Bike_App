-- IBAN ile bakiye yükleme talepleri (bitirme projesi)
-- Amaç: Kullanıcı havale/EFT yapar → talep oluşturur → admin onaylar → bakiye artar (execute_topup RPC ile)
--
-- Notlar:
-- - Bu script, projede zaten var olan `users(balance, is_admin)` ve `transactions(type='topup')`,
--   ayrıca `execute_topup(p_user_id, p_amount)` RPC'sinin var olduğunu varsayar.
-- - Dekont dosyası için Supabase Storage'da bir bucket açmanız önerilir (örn. `topup-receipts`).
--   Bu script bucket oluşturmaz.

begin;

-- 1) Talepler tablosu
create table if not exists public.topup_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  amount numeric not null check (amount > 0),
  reference_code text not null,
  bank_name text null,
  note text null,
  receipt_path text null,
  status text not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  reviewed_by uuid null references public.users(id) on delete set null,
  reviewed_at timestamptz null,
  rejection_reason text null,
  created_at timestamptz not null default now()
);

create index if not exists topup_requests_user_id_created_at_idx
  on public.topup_requests (user_id, created_at desc);

create index if not exists topup_requests_status_created_at_idx
  on public.topup_requests (status, created_at desc);

-- 2) RLS
alter table public.topup_requests enable row level security;

-- Kullanıcı: kendi taleplerini görür
drop policy if exists "topup_requests_select_own" on public.topup_requests;
create policy "topup_requests_select_own"
on public.topup_requests
for select
to authenticated
using (auth.uid() = user_id);

-- Kullanıcı: talep oluşturur (sadece kendisi için, sadece pending)
drop policy if exists "topup_requests_insert_own" on public.topup_requests;
create policy "topup_requests_insert_own"
on public.topup_requests
for insert
to authenticated
with check (
  auth.uid() = user_id
  and status = 'pending'
  and reviewed_by is null
  and reviewed_at is null
);

-- Kullanıcı: pending iken iptal edebilir (cancelled)
drop policy if exists "topup_requests_cancel_own" on public.topup_requests;
create policy "topup_requests_cancel_own"
on public.topup_requests
for update
to authenticated
using (auth.uid() = user_id and status = 'pending')
with check (auth.uid() = user_id and status in ('pending','cancelled'));

-- Admin: is_admin=true ise her şeyi görebilir/güncelleyebilir
drop policy if exists "topup_requests_admin_all" on public.topup_requests;
create policy "topup_requests_admin_all"
on public.topup_requests
for all
to authenticated
using (exists(select 1 from public.users u where u.id = auth.uid() and u.is_admin = true))
with check (exists(select 1 from public.users u where u.id = auth.uid() and u.is_admin = true));

-- 3) Admin kontrol helper (SQL tarafı)
create or replace function public.is_admin(p_user_id uuid)
returns boolean
language sql
stable
as $$
  select coalesce((select u.is_admin from public.users u where u.id = p_user_id), false);
$$;

-- 4) Admin: talebi onayla (atomik)
create or replace function public.approve_topup_request(
  p_request_id uuid,
  p_admin_id uuid
)
returns public.topup_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.topup_requests;
  v_new_balance numeric;
begin
  if not public.is_admin(p_admin_id) then
    raise exception 'Yetkisiz';
  end if;

  select * into v_req
  from public.topup_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'Talep bulunamadı';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'Talep durumu uygun değil: %', v_req.status;
  end if;

  -- Var olan RPC ile bakiye + transaction(topup) kaydı
  select public.execute_topup(v_req.user_id, v_req.amount) into v_new_balance;

  update public.topup_requests
  set status = 'approved',
      reviewed_by = p_admin_id,
      reviewed_at = now(),
      rejection_reason = null
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$$;

-- 5) Admin: talebi reddet
create or replace function public.reject_topup_request(
  p_request_id uuid,
  p_admin_id uuid,
  p_reason text
)
returns public.topup_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_req public.topup_requests;
begin
  if not public.is_admin(p_admin_id) then
    raise exception 'Yetkisiz';
  end if;

  select * into v_req
  from public.topup_requests
  where id = p_request_id
  for update;

  if not found then
    raise exception 'Talep bulunamadı';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'Talep durumu uygun değil: %', v_req.status;
  end if;

  update public.topup_requests
  set status = 'rejected',
      reviewed_by = p_admin_id,
      reviewed_at = now(),
      rejection_reason = nullif(trim(p_reason), '')
  where id = p_request_id
  returning * into v_req;

  return v_req;
end;
$$;

commit;

