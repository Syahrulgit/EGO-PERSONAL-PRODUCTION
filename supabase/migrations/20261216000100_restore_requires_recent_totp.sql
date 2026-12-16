-- Require a recent TOTP verification only for backup restore.
-- Ordinary finance RPCs and everyday sessions are not changed.
-- Move the reviewed atomic implementation behind a private schema boundary;
-- the public RPC below is the only authenticated entry point.
begin;

create schema if not exists ego_private;
revoke all on schema ego_private from public, anon, authenticated;

do $move_restore$
begin
  if pg_catalog.to_regprocedure('public.ego_restore_backup(jsonb,boolean)') is not null
     and pg_catalog.to_regprocedure('ego_private.ego_restore_backup_approved_internal(jsonb,boolean)') is null then
    alter function public.ego_restore_backup(jsonb, boolean) set schema ego_private;
    alter function ego_private.ego_restore_backup(jsonb, boolean)
      rename to ego_restore_backup_approved_internal;
  end if;
end
$move_restore$;

revoke all on function ego_private.ego_restore_backup_approved_internal(jsonb, boolean) from public;
revoke all on function ego_private.ego_restore_backup_approved_internal(jsonb, boolean) from anon;
revoke all on function ego_private.ego_restore_backup_approved_internal(jsonb, boolean) from authenticated;

create or replace function public.ego_restore_backup(
  p_backup jsonb,
  p_owner_confirmed boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_owner uuid := auth.uid();
  v_claims jsonb := coalesce(nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb, '{}'::jsonb);
  v_totp_recent boolean := false;
begin
  if v_owner is null then
    raise exception 'Autentikasi akun diperlukan untuk pemulihan.' using errcode = '28000';
  end if;
  if not ego_authz.can_access_financial_data() then
    raise exception 'Akun belum disetujui Owner untuk mengakses data keuangan.' using errcode = '42501';
  end if;
  if coalesce(v_claims->>'aal', 'aal1') <> 'aal2'
     or pg_catalog.jsonb_typeof(v_claims->'amr') <> 'array' then
    raise exception 'Masukkan kode Authenticator sebelum memulihkan cadangan.' using errcode = '42501';
  end if;
  select exists (
    select 1
    from pg_catalog.jsonb_array_elements(v_claims->'amr') as method(value)
    where method.value->>'method' in ('totp', 'mfa/totp')
      and coalesce(method.value->>'timestamp', '') ~ '^[0-9]+([.][0-9]+)?$'
      and pg_catalog.to_timestamp((method.value->>'timestamp')::double precision)
          between pg_catalog.clock_timestamp() - interval '5 minutes'
              and pg_catalog.clock_timestamp() + interval '30 seconds'
  ) into v_totp_recent;
  if not v_totp_recent then
    raise exception 'Verifikasi Authenticator sudah kedaluwarsa. Masukkan kode baru.' using errcode = '42501';
  end if;
  return ego_private.ego_restore_backup_approved_internal(p_backup, p_owner_confirmed);
end;
$function$;

revoke all on function public.ego_restore_backup(jsonb, boolean) from public;
revoke all on function public.ego_restore_backup(jsonb, boolean) from anon;
grant execute on function public.ego_restore_backup(jsonb, boolean) to authenticated;
comment on function public.ego_restore_backup(jsonb, boolean) is
  'Atomic additive-only EGO backup restore. Requires authenticated approved account, explicit in-app confirmation, and recent TOTP MFA verification (5-minute window).';
commit;
