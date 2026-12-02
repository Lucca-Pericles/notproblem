-- Allow authenticated users to delete only their own occurrences.
-- Related investigations, actions, results and learnings are removed by the
-- existing ON DELETE CASCADE foreign keys.
grant delete on table public.occurrences to authenticated;

drop policy if exists "occurrences_delete_own" on public.occurrences;
create policy "occurrences_delete_own"
on public.occurrences for delete to authenticated
using ((select auth.uid()) = user_id);
