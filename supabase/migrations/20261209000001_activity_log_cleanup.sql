-- Activity log: one entry per account change, and no leftovers from the tip line.
--
-- 1. When an admin creates, disables, resets or deletes an account, the admin-users function changes the
--    profile *and* writes a descriptive log entry ("created admin account x@y.org", by the admin).
--    The generic row logger also fired for the profile change itself, and since that change is made by
--    the function (not by a signed-in person) it showed up as a second entry by "system" with no details.
--    The logger now skips profile changes that have no signed-in person behind them. Changes people make
--    to their own profile (such as renaming themselves) are still logged, and so are the descriptive
--    entries, including the system's own ("temporary password expired for …").
--
-- 2. Clean up what that left in the existing log: the duplicate "system" entries (only those that sit
--    right next to the matching descriptive entry for the same account), and the entries about tips,
--    which no longer exist.

create or replace function public.audit_row() returns trigger
  language plpgsql security definer set search_path = ''
as $$
declare
  old_j jsonb;
  new_j jsonb;
  rid   text;
  changed text;
begin
  -- Account changes made by the system itself log their own, better entry (see above).
  if tg_table_name = 'profiles' and auth.uid() is null then return null; end if;

  old_j := case when tg_op in ('UPDATE', 'DELETE') then to_jsonb(old) end;
  new_j := case when tg_op in ('INSERT', 'UPDATE') then to_jsonb(new) end;
  rid := coalesce(new_j ->> 'id', old_j ->> 'id', new_j ->> 'key', old_j ->> 'key');
  if tg_op = 'UPDATE' then
    select string_agg(k, ', ' order by k) into changed
    from jsonb_object_keys(new_j) k
    where new_j -> k is distinct from old_j -> k
      and k not in ('last_edited_at', 'temp_password_expires_at', 'temp_password_revoked_at');
    if changed is null then return null; end if;
  end if;
  insert into public.audit_log (actor, actor_email, table_name, op, row_id, summary)
  values (
    auth.uid(),
    (select p.email from public.profiles p where p.id = auth.uid()),
    tg_table_name, tg_op, rid,
    coalesce(changed, coalesce(new_j ->> 'title', new_j ->> 'name', new_j ->> 'question', old_j ->> 'title', old_j ->> 'name', old_j ->> 'question', ''))
  );
  return null;
end;
$$;

delete from public.audit_log a
where a.table_name = 'profiles' and a.actor is null and a.op in ('INSERT', 'UPDATE', 'DELETE')
  and exists (
    select 1 from public.audit_log b
    where b.table_name = 'profiles' and b.op = 'ACCOUNT' and b.row_id = a.row_id
      and abs(extract(epoch from (b.at - a.at))) <= 10
  );

delete from public.audit_log where table_name = 'tips';
