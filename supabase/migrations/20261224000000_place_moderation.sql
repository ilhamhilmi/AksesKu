-- Only the Edge Function can submit a moderation decision.
revoke execute on function public.create_place_post(
  text, "PlaceCategory", text, text[], numeric, numeric, text[]
) from public, anon, authenticated;

alter table public.mobile_notifications
  drop constraint mobile_notifications_type_check,
  add constraint mobile_notifications_type_check
    check (type in ('LIKE', 'BADGE', 'POST_REJECTED', 'POST_REMOVED'));

alter table public.places
  add column report_review_claimed_at timestamptz,
  add column report_reviewed_at timestamptz;

create table public.place_reports (
  place_id uuid not null references public.places(id) on delete cascade,
  reporter_id uuid not null references auth.users(id) on delete cascade,
  reasons text[] not null,
  note text not null,
  created_at timestamptz not null default now(),
  primary key (place_id, reporter_id)
);

alter table public.place_reports enable row level security;
revoke all on public.place_reports from public, anon, authenticated;

create function public.create_moderated_place_post(
  p_user uuid,
  p_name text,
  p_category "PlaceCategory",
  p_description text,
  p_facilities text[],
  p_latitude numeric,
  p_longitude numeric,
  p_photo_paths text[],
  p_photo_urls text[],
  p_relevant boolean
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
  v_description text := btrim(coalesce(p_description, ''));
  v_slug text;
  v_place_id uuid;
begin
  if p_relevant is null or p_category is null
    or char_length(v_name) not between 1 and 120
    or char_length(v_description) not between 1 and 4000
    or p_latitude is null or p_latitude not between -90 and 90
    or p_longitude is null or p_longitude not between -180 and 180
    or p_photo_paths is null or cardinality(p_photo_paths) not between 1 and 3
    or p_photo_urls is null or cardinality(p_photo_paths) <> cardinality(p_photo_urls)
    or exists (
      select 1 from unnest(p_photo_paths) as photo(path)
      where path is null or split_part(path, '/', 1) <> p_user::text
        or not exists (
          select 1 from storage.objects where bucket_id = 'place-photos' and name = photo.path
        )
    ) then
    raise exception 'INVALID_POST' using errcode = '22023';
  end if;

  -- Keep the existing fallback for accounts without a profile.
  insert into public.profiles (id, email, name, updated_at)
  select u.id,
    coalesce(nullif(u.email, ''), u.id::text || '@rangkul.local'),
    left(coalesce(
      nullif(u.raw_user_meta_data->>'name', ''),
      nullif(split_part(coalesce(u.email, ''), '@', 1), ''),
      'Pengguna Rangkul'
    ), 80),
    now()
  from auth.users u
  where u.id = p_user
  on conflict do nothing;

  if not p_relevant then
    insert into public.mobile_notifications (user_id, type, place_name)
    values (p_user, 'POST_REJECTED', v_name);
    return false;
  end if;

  v_slug := btrim(regexp_replace(lower(v_name), '[^a-z0-9]+', '-', 'g'), '-');
  v_slug := left(coalesce(nullif(v_slug, ''), 'tempat'), 60) || '-'
    || substr(replace(gen_random_uuid()::text, '-', ''), 1, 6);

  insert into public.places (
    slug, name, category, description, facilities, latitude, longitude,
    status, created_by, updated_at, published_at, moderated_at
  ) values (
    v_slug, v_name, p_category, v_description, coalesce(p_facilities, '{}'),
    round(p_latitude, 6), round(p_longitude, 6),
    'PUBLISHED', p_user, now(), now(), now()
  ) returning id into v_place_id;

  insert into public.place_photos (place_id, url, alt, sort_order, created_by)
  select v_place_id, url, 'Foto ' || position || ' untuk ' || v_name,
    (position - 1)::integer, p_user
  from unnest(p_photo_urls) with ordinality as photo(url, position);

  return true;
end;
$$;

create function public.record_place_report(
  p_user uuid, p_place uuid, p_reasons text[], p_note text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_place public.places%rowtype;
  v_claim timestamptz := clock_timestamp();
begin
  if p_reasons is null or cardinality(p_reasons) not between 1 and 5
    or array_position(p_reasons, null) is not null
    or not (p_reasons <@ array[
      'incorrect_information', 'inappropriate_content', 'spam', 'not_accessibility_related', 'other'
    ])
    or char_length(coalesce(p_note, '')) > 300 then
    raise exception 'INVALID_REPORT' using errcode = '22023';
  end if;

  -- Serialize reports and the threshold check for this post.
  select * into v_place from public.places where id = p_place for update;
  if not found or v_place.status <> 'PUBLISHED' or v_place.archived_at is not null then
    raise exception 'POST_UNAVAILABLE' using errcode = 'P0002';
  end if;
  if v_place.created_by = p_user then
    raise exception 'SELF_REPORT' using errcode = '22023';
  end if;

  insert into public.place_reports (place_id, reporter_id, reasons, note)
  values (p_place, p_user, p_reasons, coalesce(p_note, ''))
  on conflict (place_id, reporter_id) do nothing;

  if v_place.report_reviewed_at is not null
    or v_place.report_review_claimed_at > v_claim - interval '1 minute'
    or (select count(*) from public.place_reports where place_id = p_place) < 5 then
    return null;
  end if;

  update public.places set report_review_claimed_at = v_claim where id = p_place;
  return jsonb_build_object(
    'claim', v_claim, 'name', v_place.name,
    'category', v_place.category, 'description', v_place.description
  );
end;
$$;

create function public.finish_place_report_review(
  p_place uuid, p_claim timestamptz, p_relevant boolean
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_place public.places%rowtype;
begin
  update public.places set report_review_claimed_at = null
  where id = p_place and report_review_claimed_at = p_claim
  returning * into v_place;

  if not found or p_relevant is null or v_place.status <> 'PUBLISHED'
    or v_place.archived_at is not null then
    return;
  end if;

  if p_relevant then
    update public.places set report_reviewed_at = now() where id = p_place;
    return;
  end if;

  update public.places
  set status = 'ARCHIVED', archived_at = now(), report_reviewed_at = now(),
      moderated_at = now(), updated_at = now(),
      moderation_note = 'Teks postingan tidak relevan dengan aksesibilitas tempat.'
  where id = p_place;

  if v_place.created_by is not null then
    -- Without a place FK, the owner's notice survives eventual hard deletion.
    insert into public.mobile_notifications (user_id, type, place_name)
    values (v_place.created_by, 'POST_REMOVED', v_place.name);
  end if;
end;
$$;

revoke all on function public.create_moderated_place_post(
  uuid, text, "PlaceCategory", text, text[], numeric, numeric, text[], text[], boolean
) from public, anon, authenticated;
revoke all on function public.record_place_report(uuid, uuid, text[], text)
  from public, anon, authenticated;
revoke all on function public.finish_place_report_review(uuid, timestamptz, boolean)
  from public, anon, authenticated;

grant execute on function public.create_moderated_place_post(
  uuid, text, "PlaceCategory", text, text[], numeric, numeric, text[], text[], boolean
) to service_role;
grant execute on function public.record_place_report(uuid, uuid, text[], text) to service_role;
grant execute on function public.finish_place_report_review(uuid, timestamptz, boolean) to service_role;

notify pgrst, 'reload schema';
