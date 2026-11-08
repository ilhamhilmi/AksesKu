-- RPC like untuk aplikasi mobile.
-- Additive: tidak mengubah tabel/view yang dipakai web. Web menulis lewat
-- Prisma (role DB), jadi revoke grant di bawah tidak memengaruhinya.

create or replace function public.toggle_place_like(p_place_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := auth.uid();
  v_liked boolean;
  v_count bigint;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED' using errcode = '42501';
  end if;

  -- FK place_likes.user_id -> profiles.id. Akun web sudah punya profil;
  -- ini jaring aman untuk akun yang baru dibuat dari mobile.
  insert into public.profiles (id, email, name, updated_at)
  select
    u.id,
    coalesce(nullif(u.email, ''), u.id::text || '@rangkul.local'),
    left(
      coalesce(
        nullif(u.raw_user_meta_data->>'name', ''),
        nullif(split_part(coalesce(u.email, ''), '@', 1), ''),
        'Pengguna Rangkul'
      ),
      80
    ),
    now()
  from auth.users u
  where u.id = v_user
  on conflict do nothing;

  if not exists (
    select 1
    from public.places
    where id = p_place_id
      and status = 'PUBLISHED'
      and archived_at is null
  ) then
    raise exception 'PLACE_NOT_AVAILABLE' using errcode = 'P0002';
  end if;

  delete from public.place_likes
  where place_id = p_place_id and user_id = v_user
  returning true into v_liked;

  if v_liked is null then
    insert into public.place_likes (place_id, user_id)
    values (p_place_id, v_user)
    on conflict (place_id, user_id) do nothing;
    v_liked := true;
  else
    v_liked := false;
  end if;

  select count(*) into v_count
  from public.place_likes
  where place_id = p_place_id;

  return jsonb_build_object('liked', v_liked, 'like_count', v_count);
end;
$$;

-- Dipakai saat feed dimuat supaya ikon jempol akurat setelah app dibuka ulang.
create or replace function public.my_place_likes(p_place_ids uuid[])
returns setof uuid
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select pl.place_id
  from public.place_likes pl
  where pl.user_id = auth.uid()
    and pl.place_id = any(p_place_ids);
$$;

-- Sebelumnya anon/authenticated bisa INSERT/DELETE place_likes langsung.
-- Tutup; penulisan hanya lewat RPC security definer di atas.
revoke insert, update, delete on public.place_likes
  from public, anon, authenticated;

revoke all on function public.toggle_place_like(uuid) from public, anon;
revoke all on function public.my_place_likes(uuid[]) from public, anon;
grant execute on function public.toggle_place_like(uuid) to authenticated;
grant execute on function public.my_place_likes(uuid[]) to authenticated;

notify pgrst, 'reload schema';
