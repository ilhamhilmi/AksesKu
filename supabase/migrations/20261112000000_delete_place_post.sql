-- RPC hapus postingan dari mobile. Hanya pemilik yang boleh menghapus.
-- Foto di storage dihapus klien setelah baris database terhapus.

create or replace function public.delete_place_post(p_place_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED' using errcode = '42501';
  end if;

  delete from public.places
  where id = p_place_id and created_by = v_user;

  if not found then
    raise exception 'NOT_FOUND_OR_NOT_OWNER' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.delete_place_post(uuid) from public, anon;
grant execute on function public.delete_place_post(uuid) to authenticated;

notify pgrst, 'reload schema';
