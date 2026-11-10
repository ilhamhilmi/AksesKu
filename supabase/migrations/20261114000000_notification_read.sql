-- Status baca notifikasi mobile. Additive: kolom baru + RPC baca semua.
-- Klien tidak punya grant UPDATE, jadi penandaan dibaca lewat fungsi ini.

alter table public.mobile_notifications
  add column if not exists read_at timestamptz;

-- Like baru membuat notifikasi LIKE terkait kembali belum dibaca.
create or replace function public.mark_mobile_like_unread()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_owner uuid;
begin
  select p.created_by into v_owner
  from public.places p
  where p.id = new.place_id;

  if v_owner is not null and v_owner <> new.user_id then
    update public.mobile_notifications
    set read_at = null
    where user_id = v_owner and type = 'LIKE' and place_id = new.place_id;
  end if;

  return null;
end;
$$;

drop trigger if exists mobile_notifications_mark_unread
  on public.place_likes;
create trigger mobile_notifications_mark_unread
  after insert on public.place_likes
  for each row execute function public.mark_mobile_like_unread();

create or replace function public.mark_mobile_notifications_read()
returns void
language sql
security definer
set search_path = public, pg_temp
as $$
  update public.mobile_notifications
  set read_at = now()
  where user_id = auth.uid() and read_at is null;
$$;

revoke all on function public.mark_mobile_notifications_read() from public, anon;
grant execute on function public.mark_mobile_notifications_read() to authenticated;

notify pgrst, 'reload schema';
