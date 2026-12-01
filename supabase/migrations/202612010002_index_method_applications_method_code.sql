-- Cover the catalog foreign key used by historical and administrative lookups.
create index if not exists method_applications_method_code_idx
  on public.method_applications (method_code);
