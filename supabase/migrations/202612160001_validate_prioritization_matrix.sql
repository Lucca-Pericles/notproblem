-- The completion RPC and its grants are defined in 202612160002_derive_method_summaries.sql.
create policy "prioritization_matrix_insert_draft_only"
on public.method_applications as restrictive for insert to authenticated
with check (method_code <> 'prioritization_matrix' or status = 'draft');
