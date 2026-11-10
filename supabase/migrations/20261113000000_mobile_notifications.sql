-- Kotak masuk notifikasi aplikasi mobile: like per postingan + upgrade badge.
-- Additive: tabel dan trigger baru, tidak mengubah tabel/view yang dipakai web.

create table if not exists public.mobile_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  type text not null check (type in ('LIKE', 'BADGE')),
  place_id uuid references public.places(id) on delete cascade,
  level smallint,
  place_name text not null default '',
  cover_url text,
  actor_names text[] not null default '{}',
  actor_avatars text[] not null default '{}',
  like_total integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (type <> 'LIKE' or place_id is not null),
  check (type <> 'BADGE' or level is not null)
);

create unique index if not exists mobile_notifications_like_key
  on public.mobile_notifications (user_id, place_id) where type = 'LIKE';

create unique index if not exists mobile_notifications_badge_key
  on public.mobile_notifications (user_id, level) where type = 'BADGE';

create index if not exists mobile_notifications_inbox
  on public.mobile_notifications (user_id, updated_at desc);

alter table public.mobile_notifications enable row level security;

drop policy if exists "mobile notifications read own"
  on public.mobile_notifications;
create policy "mobile notifications read own"
  on public.mobile_notifications
  for select
  to authenticated
  using (user_id = auth.uid());

-- Hanya trigger yang menulis. Klien cukup membaca.
revoke all on public.mobile_notifications from public, anon, authenticated;
grant select on public.mobile_notifications to authenticated;

-- Satu notifikasi LIKE per (pemilik postingan, postingan), selalu diperbarui
-- dengan 2 penyuka terakhir. Notifikasi BADGE dibuat saat total like pemilik
-- tepat melewati 25/50/100.
create or replace function public.sync_mobile_notifications()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_place_id uuid;
  v_owner uuid;
  v_place_name text;
  v_cover text;
  v_total int;
  v_names text[];
  v_avatars text[];
  v_level smallint;
begin
  if tg_op = 'DELETE' then
    v_place_id := old.place_id;
  else
    v_place_id := new.place_id;
  end if;

  select p.created_by, p.name into v_owner, v_place_name
  from public.places p
  where p.id = v_place_id;

  -- Cascade hapus tempat: baris notifikasi ikut terhapus lewat FK.
  if v_owner is null then
    return null;
  end if;

  select
    count(*)::int,
    coalesce(
      (array_agg(
        coalesce(nullif(pr.name, ''), 'Pengguna')
        order by pl.created_at desc, pl.id desc
      ))[1:2],
      '{}'
    ),
    coalesce(
      (array_agg(coalesce(pr.avatar_url, '') order by pl.created_at desc, pl.id desc))[1:2],
      '{}'
    )
  into v_total, v_names, v_avatars
  from public.place_likes pl
  join public.profiles pr on pr.id = pl.user_id
  where pl.place_id = v_place_id
    and pl.user_id <> v_owner;

  if v_total = 0 then
    delete from public.mobile_notifications
    where user_id = v_owner and type = 'LIKE' and place_id = v_place_id;
  else
    select ph.url into v_cover
    from public.place_photos ph
    where ph.place_id = v_place_id
    order by ph.sort_order
    limit 1;

    insert into public.mobile_notifications (
      user_id, type, place_id, place_name, cover_url, actor_names,
      actor_avatars, like_total, updated_at
    ) values (
      v_owner, 'LIKE', v_place_id, v_place_name, v_cover, v_names,
      v_avatars, v_total, now()
    )
    on conflict (user_id, place_id) where type = 'LIKE'
    do update set
      place_name = excluded.place_name,
      cover_url = excluded.cover_url,
      actor_names = excluded.actor_names,
      actor_avatars = excluded.actor_avatars,
      like_total = excluded.like_total,
      updated_at = now();
  end if;

  if tg_op <> 'INSERT' then
    return null;
  end if;

  select count(*)::int into v_total
  from public.place_likes pl
  join public.places p on p.id = pl.place_id
  where p.created_by = v_owner
    and p.status = 'PUBLISHED'
    and p.archived_at is null;

  v_level := case v_total when 25 then 1 when 50 then 2 when 100 then 3 end;
  if v_level is not null then
    insert into public.mobile_notifications (user_id, type, level, updated_at)
    values (v_owner, 'BADGE', v_level, now())
    on conflict (user_id, level) where type = 'BADGE' do nothing;
  end if;

  return null;
end;
$$;

drop trigger if exists mobile_notifications_on_place_like
  on public.place_likes;
create trigger mobile_notifications_on_place_like
  after insert or delete on public.place_likes
  for each row execute function public.sync_mobile_notifications();

-- Isi awal dari like yang sudah ada supaya kotak masuk langsung terisi.
insert into public.mobile_notifications (
  user_id, type, place_id, place_name, cover_url, actor_names, actor_avatars,
  like_total, updated_at
)
select
  p.created_by,
  'LIKE',
  p.id,
  p.name,
  (
    select ph.url
    from public.place_photos ph
    where ph.place_id = p.id
    order by ph.sort_order
    limit 1
  ),
  coalesce(
    (array_agg(
      coalesce(nullif(pr.name, ''), 'Pengguna')
      order by pl.created_at desc, pl.id desc
    ))[1:2],
    '{}'
  ),
  coalesce(
    (array_agg(
      coalesce(pr.avatar_url, '') order by pl.created_at desc, pl.id desc
    ))[1:2],
    '{}'
  ),
  count(*)::int,
  now()
from public.place_likes pl
join public.places p on p.id = pl.place_id
join public.profiles pr on pr.id = pl.user_id
where pl.user_id <> p.created_by
group by p.id, p.created_by, p.name
on conflict (user_id, place_id) where type = 'LIKE' do nothing;

insert into public.mobile_notifications (user_id, type, level, updated_at)
select
  t.user_id,
  'BADGE',
  case when t.total >= 100 then 3 when t.total >= 50 then 2 else 1 end,
  now()
from (
  select p.created_by as user_id, count(*)::int as total
  from public.place_likes pl
  join public.places p on p.id = pl.place_id
  where p.status = 'PUBLISHED' and p.archived_at is null
  group by p.created_by
) t
where t.total >= 25
on conflict (user_id, level) where type = 'BADGE' do nothing;

notify pgrst, 'reload schema';
