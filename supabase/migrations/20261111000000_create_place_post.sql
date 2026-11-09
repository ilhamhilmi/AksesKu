-- RPC buat postingan dari mobile. Tanpa moderasi: langsung PUBLISHED.
-- Tabel places/place_photos hanya punya policy SELECT, jadi penulisan lewat
-- fungsi security definer ini.

create or replace function public.create_place_post(
  p_name text,
  p_category "PlaceCategory",
  p_description text,
  p_facilities text[],
  p_latitude numeric,
  p_longitude numeric,
  p_photo_urls text[]
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := auth.uid();
  v_name text := btrim(coalesce(p_name, ''));
  v_description text := btrim(coalesce(p_description, ''));
  v_slug text;
  v_place_id uuid;
  v_url text;
  v_index integer := 0;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED' using errcode = '42501';
  end if;

  if v_name = '' or char_length(v_name) > 120 then
    raise exception 'INVALID_NAME' using errcode = '22023';
  end if;

  if v_description = '' or char_length(v_description) > 4000 then
    raise exception 'INVALID_DESCRIPTION' using errcode = '22023';
  end if;

  if p_latitude is null or p_longitude is null
    or p_latitude < -90 or p_latitude > 90
    or p_longitude < -180 or p_longitude > 180 then
    raise exception 'INVALID_COORDINATES' using errcode = '22023';
  end if;

  if p_photo_urls is null
    or cardinality(p_photo_urls) not between 1 and 3 then
    raise exception 'INVALID_PHOTOS' using errcode = '22023';
  end if;

  -- Foto harus dari folder milik pemanggil di bucket place-photos.
  foreach v_url in array p_photo_urls loop
    if position('/place-photos/' || v_user::text || '/' in v_url) = 0 then
      raise exception 'INVALID_PHOTOS' using errcode = '22023';
    end if;
  end loop;

  -- FK places.created_by -> profiles.id.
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

  v_slug := btrim(regexp_replace(lower(v_name), '[^a-z0-9]+', '-', 'g'), '-');
  if v_slug = '' then
    v_slug := 'tempat';
  end if;
  v_slug := left(v_slug, 60) || '-'
    || substr(replace(gen_random_uuid()::text, '-', ''), 1, 6);

  insert into public.places (
    slug, name, category, description, facilities, latitude, longitude,
    status, created_by, updated_at, published_at
  ) values (
    v_slug, v_name, p_category, v_description, coalesce(p_facilities, '{}'),
    round(p_latitude, 6), round(p_longitude, 6),
    'PUBLISHED', v_user, now(), now()
  )
  returning id into v_place_id;

  foreach v_url in array p_photo_urls loop
    insert into public.place_photos (place_id, url, alt, sort_order, created_by)
    values (
      v_place_id, v_url, 'Foto ' || (v_index + 1) || ' untuk ' || v_name,
      v_index, v_user
    );
    v_index := v_index + 1;
  end loop;

  return v_place_id;
end;
$$;

revoke all on function public.create_place_post(
  text, "PlaceCategory", text, text[], numeric, numeric, text[]
) from public, anon;
grant execute on function public.create_place_post(
  text, "PlaceCategory", text, text[], numeric, numeric, text[]
) to authenticated;

notify pgrst, 'reload schema';
