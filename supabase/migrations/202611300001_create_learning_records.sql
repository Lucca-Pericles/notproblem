create table if not exists public.learning_records (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  context_summary text not null,
  lesson_learned text not null,
  method_used text,
  action_taken text,
  tags text[] not null default '{}',
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_learning_records_author_id
  on public.learning_records (author_id);

create index if not exists idx_learning_records_created_at
  on public.learning_records (created_at desc);

alter table public.learning_records enable row level security;

create policy "Authenticated users can read learning records"
  on public.learning_records
  for select
  to authenticated
  using (true);

create policy "Authenticated users can insert their own learning records"
  on public.learning_records
  for insert
  to authenticated
  with check (auth.uid() = author_id);

create policy "Authors can update their own learning records"
  on public.learning_records
  for update
  to authenticated
  using (auth.uid() = author_id)
  with check (auth.uid() = author_id);
