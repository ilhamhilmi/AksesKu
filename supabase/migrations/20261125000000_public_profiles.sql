-- Public handles are separate from private login emails and mutable Auth metadata.
alter table public.profiles add column username text
  check (username ~ '^[A-Za-z0-9._]{3,30}$');
create unique index profiles_username_ci on public.profiles (lower(username));

create function public.initial_profile_username(p_id uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare candidate text;
begin
  select trim(raw_user_meta_data->>'username') into candidate
    from auth.users where id = p_id;
  loop
    if candidate ~ '^[A-Za-z0-9._]{3,30}$' then
      perform pg_advisory_xact_lock(hashtext(lower(candidate)));
      if not exists (select 1 from public.profiles where lower(username) = lower(candidate))
      then return candidate; end if;
    end if;
    candidate := 'user_' || left(replace(gen_random_uuid()::text, '-', ''), 16);
  end loop;
end;
$$;
revoke all on function public.initial_profile_username(uuid) from public, anon, authenticated;

do $$
declare r record;
begin
  for r in select id from public.profiles order by created_at, id loop
    update public.profiles set username = public.initial_profile_username(r.id) where id = r.id;
  end loop;
end;
$$;
create function public.set_initial_profile_username() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.username is null then
    new.username := public.initial_profile_username(new.id);
  end if;
  return new;
end;
$$;
revoke all on function public.set_initial_profile_username() from public, anon, authenticated;
create trigger set_initial_profile_username before insert on public.profiles
for each row execute function public.set_initial_profile_username();
alter table public.profiles alter column username set not null;

create view public.profile_directory with (security_invoker=true) as
  select id, username, name, avatar_url from public.profiles;
revoke all on public.profile_directory from public, anon, authenticated;
grant select on public.profile_directory to authenticated;

create function public.search_profiles(p_query text)
returns setof public.profile_directory language sql stable security invoker set search_path = '' as $$
  select p.* from public.profile_directory p,
    (select lower(trim(left(p_query, 100))) as q) term
  where q <> '' and (strpos(lower(p.username), q) > 0 or strpos(lower(p.name), q) > 0)
  order by (lower(p.username) = q) desc, lower(p.username)
  limit 30;
$$;
revoke all on function public.search_profiles(text) from public, anon;
grant execute on function public.search_profiles(text) to authenticated;

insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('profile-avatars', 'profile-avatars', true, 5242880, array['image/png']);
create policy avatar_upload_own on storage.objects for insert to authenticated
with check (bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy avatar_read_own on storage.objects for select to authenticated
using (bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy avatar_delete_own on storage.objects for delete to authenticated
using (bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
notify pgrst, 'reload schema';
