-- Badge lonceng perlu update tanpa refresh: aktifkan Realtime untuk tabel
-- notifikasi mobile. RLS tetap membatasi event ke baris milik pengguna.

-- Filter Realtime membaca kolom user_id, termasuk pada UPDATE.
alter table public.mobile_notifications replica identity full;

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'mobile_notifications'
  ) then
    alter publication supabase_realtime add table public.mobile_notifications;
  end if;
end;
$$;
