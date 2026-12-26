-- Semua akun baru (termasuk OAuth Google yang tidak punya metadata username)
-- langsung punya baris profiles. Tanpa ini komentar dan profil Google gagal.
create or replace function public.claim_signup_username() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  requested text := lower(trim(coalesce(new.raw_user_meta_data->>'username', '')));
  display_name text := left(coalesce(
    nullif(trim(coalesce(new.raw_user_meta_data->>'name', '')), ''),
    nullif(trim(coalesce(new.raw_user_meta_data->>'full_name', '')), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Pengguna AksesKu'
  ), 80);
begin
  if new.email is null then
    return new;
  end if;
  if new.raw_user_meta_data ? 'username' then
    if not coalesce(public.valid_username(requested), false) then
      raise exception 'INVALID_USERNAME' using errcode = '23514';
    end if;
    insert into public.profiles (id, email, name, username, updated_at)
    values (
      new.id,
      new.email,
      left(coalesce(nullif(trim(coalesce(new.raw_user_meta_data->>'name', '')), ''), requested), 80),
      requested,
      now()
    );
  else
    -- Username diisi trigger set_initial_profile_username.
    insert into public.profiles (id, email, name, updated_at)
    values (new.id, new.email, display_name, now());
  end if;
  return new;
end;
$$;
revoke all on function public.claim_signup_username() from public, anon, authenticated;

-- Backfill akun yang sudah ada (mis. Google) tapi belum punya profil.
do $$
declare
  account record;
begin
  for account in
    select u.id,
      coalesce(nullif(u.email, ''), u.id::text || '@rangkul.local') as email,
      coalesce(
        nullif(trim(coalesce(u.raw_user_meta_data->>'name', '')), ''),
        nullif(trim(coalesce(u.raw_user_meta_data->>'full_name', '')), ''),
        nullif(split_part(coalesce(u.email, ''), '@', 1), ''),
        'Pengguna AksesKu'
      ) as name
    from auth.users u
    where not exists (select 1 from public.profiles p where p.id = u.id)
  loop
    begin
      insert into public.profiles (id, email, name, username, updated_at)
      values (
        account.id,
        account.email,
        left(account.name, 80),
        public.initial_profile_username(account.id),
        now()
      );
    exception when unique_violation then
      null;
    end;
  end loop;
end;
$$;

notify pgrst, 'reload schema';
