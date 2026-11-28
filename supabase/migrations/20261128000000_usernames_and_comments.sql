create function public.valid_username(value text) returns boolean
language sql immutable set search_path = '' as $$
  select length(value) between 3 and 30 and value ~ '^[a-z0-9_]+([.][a-z0-9_]+)*$';
$$;

update public.profiles set username = lower(username)
where username <> lower(username) and public.valid_username(lower(username));

do $$
declare account record;
declare candidate text;
begin
  for account in select id from public.profiles where not public.valid_username(username) loop
    loop
      candidate := 'user_' || left(replace(gen_random_uuid()::text, '-', ''), 16);
      update public.profiles set username = candidate
      where id = account.id and not exists (select 1 from public.profiles where lower(username) = candidate);
      exit when found;
    end loop;
  end loop;
end;
$$;

alter table public.profiles add constraint profiles_username_format
check (public.valid_username(username));

create or replace function public.initial_profile_username(p_id uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare candidate text;
begin
  select lower(trim(raw_user_meta_data->>'username')) into candidate from auth.users where id = p_id;
  loop
    if public.valid_username(candidate) then
      perform pg_advisory_xact_lock(hashtext(candidate));
      if not exists (select 1 from public.profiles where lower(username) = candidate) then
        return candidate;
      end if;
    end if;
    candidate := 'user_' || left(replace(gen_random_uuid()::text, '-', ''), 16);
  end loop;
end;
$$;

create function public.username_available(p_username text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(public.valid_username(p_username), false)
    and not exists (select 1 from public.profiles where lower(username) = p_username);
$$;
revoke all on function public.username_available(text) from public;
grant execute on function public.username_available(text) to anon, authenticated;

-- Claim the requested username in the same transaction as sign-up, even before email confirmation.
create function public.claim_signup_username() returns trigger
language plpgsql security definer set search_path = '' as $$
declare requested text := new.raw_user_meta_data->>'username';
begin
  if new.email is null or not coalesce(new.raw_user_meta_data ? 'username', false) then
    return new;
  end if;
  if not coalesce(public.valid_username(requested), false) then
    raise exception 'INVALID_USERNAME' using errcode = '23514';
  end if;
  insert into public.profiles (id, email, name, username, updated_at)
  values (new.id, new.email, left(coalesce(nullif(trim(new.raw_user_meta_data->>'name'), ''), requested), 80), requested, now());
  return new;
end;
$$;
revoke all on function public.claim_signup_username() from public, anon, authenticated;
create trigger claim_signup_username after insert on auth.users
for each row execute function public.claim_signup_username();

create table public.place_comments (
  id uuid primary key default gen_random_uuid(),
  place_id uuid not null references public.places(id) on delete cascade,
  author_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) <= 500 and body ~ '[^[:space:]]'),
  created_at timestamptz not null default now()
);
create index place_comments_recent on public.place_comments(place_id, created_at desc, id desc);
create index place_comments_author on public.place_comments(author_id);
alter table public.place_comments enable row level security;
revoke all on public.place_comments from public, anon, authenticated;
grant select on public.place_comments to authenticated;
grant insert (place_id, body) on public.place_comments to authenticated;
create policy comments_on_published_places on public.place_comments
for select to authenticated using (
  exists (select 1 from public.places p where p.id = place_id and p.status = 'PUBLISHED' and p.archived_at is null)
);
create policy add_own_comment on public.place_comments
for insert to authenticated with check (
  author_id = (select auth.uid()) and
  exists (select 1 from public.places p where p.id = place_id and p.status = 'PUBLISHED' and p.archived_at is null)
);
notify pgrst, 'reload schema';
