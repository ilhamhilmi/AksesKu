-- Total like per pembuat postingan, untuk badge level di aplikasi mobile.
-- Additive: hanya fungsi baru, tidak mengubah tabel/view yang dipakai web.

create or replace function public.user_like_totals(p_user_ids uuid[])
returns table (user_id uuid, total_likes bigint)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select p.created_by, count(*)::bigint
  from public.place_likes pl
  join public.places p on p.id = pl.place_id
  where p.created_by = any(p_user_ids)
    and p.status = 'PUBLISHED'
    and p.archived_at is null
  group by p.created_by;
$$;

revoke all on function public.user_like_totals(uuid[]) from public, anon;
grant execute on function public.user_like_totals(uuid[]) to authenticated;

notify pgrst, 'reload schema';
