-- SYN-33 to SYN-37: persistent method catalog and resumable generic analyses.
-- Administration is authorized only by immutable Supabase Auth app_metadata.

create table if not exists public.analysis_methods (
  code text primary key check (code ~ '^[a-z][a-z0-9_]{1,63}$'),
  title text not null check (char_length(trim(title)) between 2 and 120),
  purpose text not null check (char_length(trim(purpose)) between 2 and 1000),
  limitations text not null check (char_length(trim(limitations)) between 2 and 2000),
  steps jsonb not null check (
    jsonb_typeof(steps) = 'array' and jsonb_array_length(steps) > 0
  ),
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

insert into public.analysis_methods (code, title, purpose, limitations, steps)
values
  (
    'five_whys',
    '5 Porquês',
    'Investigar uma possível causa raiz por meio de perguntas encadeadas.',
    'Pode simplificar cenários com múltiplas causas independentes.',
    '["Responder cinco perguntas encadeadas", "Revisar respostas", "Concluir hipótese de causa"]'::jsonb
  ),
  (
    'ishikawa',
    'Diagrama de Ishikawa',
    'Organizar causas potenciais por categoria e selecionar a mais relevante.',
    'Exige priorização posterior e validação das causas com evidências.',
    '["Pessoas", "Processos", "Máquinas", "Materiais", "Medidas", "Ambiente", "Priorizar causa"]'::jsonb
  ),
  (
    'pdca',
    'Ciclo PDCA',
    'Planejar, executar, verificar e ajustar uma melhoria.',
    'Depende de critérios mensuráveis para avaliar o resultado.',
    '["Plan", "Do", "Check", "Act"]'::jsonb
  ),
  (
    'prioritization_matrix',
    'Matriz de Priorização',
    'Comparar alternativas por critérios, pesos e notas objetivos.',
    'A classificação depende da qualidade dos critérios e das estimativas.',
    '["Cadastrar alternativas", "Definir critérios e pesos", "Atribuir notas", "Revisar ranking"]'::jsonb
  )
on conflict (code) do update
set title = excluded.title,
    purpose = excluded.purpose,
    limitations = excluded.limitations,
    steps = excluded.steps,
    updated_at = now();

alter table public.analysis_methods enable row level security;
revoke all on table public.analysis_methods from anon, authenticated;
grant select on table public.analysis_methods to authenticated;

create policy "analysis_methods_authenticated_read"
on public.analysis_methods for select to authenticated
using (true);

create table if not exists public.method_applications (
  id uuid primary key default gen_random_uuid(),
  occurrence_id uuid not null references public.occurrences(id) on delete cascade,
  method_code text not null references public.analysis_methods(code) on delete restrict,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  status text not null default 'draft' check (status in ('draft', 'completed')),
  answers jsonb not null default '{}'::jsonb check (
    jsonb_typeof(answers) = 'object' and
    octet_length(answers::text) <= 65536
  ),
  final_summary jsonb check (
    final_summary is null or (
      jsonb_typeof(final_summary) = 'object' and
      octet_length(final_summary::text) <= 16384
    )
  ),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (occurrence_id, method_code),
  constraint completed_method_application_has_summary check (
    status <> 'completed' or
    (final_summary is not null and final_summary <> '{}'::jsonb)
  )
);

alter table public.method_applications enable row level security;
revoke all on table public.method_applications from anon, authenticated;
grant select, insert on table public.method_applications to authenticated;
grant update (answers) on table public.method_applications to authenticated;

create index if not exists method_applications_user_id_idx
  on public.method_applications (user_id);
create index if not exists method_applications_occurrence_id_idx
  on public.method_applications (occurrence_id);

create policy "method_applications_select_own"
on public.method_applications for select to authenticated
using ((select auth.uid()) = user_id);

create policy "method_applications_insert_own_active_method"
on public.method_applications for insert to authenticated
with check (
  (select auth.uid()) = user_id and
  exists (
    select 1 from public.occurrences
    where occurrences.id = occurrence_id
      and occurrences.user_id = (select auth.uid())
      and occurrences.status in ('registered', 'investigating')
  ) and
  exists (
    select 1 from public.analysis_methods
    where analysis_methods.code = method_code
      and analysis_methods.archived_at is null
  )
);

create policy "method_applications_update_own_draft"
on public.method_applications for update to authenticated
using ((select auth.uid()) = user_id and status = 'draft')
with check ((select auth.uid()) = user_id);

drop trigger if exists analysis_methods_set_updated_at
  on public.analysis_methods;
create trigger analysis_methods_set_updated_at
  before update on public.analysis_methods
  for each row execute procedure private.set_updated_at();

drop trigger if exists method_applications_set_updated_at
  on public.method_applications;
create trigger method_applications_set_updated_at
  before update on public.method_applications
  for each row execute procedure private.set_updated_at();

drop trigger if exists method_applications_mark_occurrence_investigating
  on public.method_applications;
create trigger method_applications_mark_occurrence_investigating
  after insert on public.method_applications
  for each row execute procedure private.mark_occurrence_investigating();

create or replace function public.archive_analysis_method(method_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') <> 'admin' then
    raise exception 'Apenas administradores podem arquivar métodos.'
      using errcode = '42501';
  end if;

  update public.analysis_methods
  set archived_at = coalesce(archived_at, now())
  where analysis_methods.code = archive_analysis_method.method_code;

  if not found then
    raise exception 'Método não encontrado.' using errcode = 'P0002';
  end if;
end;
$$;

create or replace function public.restore_analysis_method(method_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') <> 'admin' then
    raise exception 'Apenas administradores podem reativar métodos.'
      using errcode = '42501';
  end if;

  update public.analysis_methods
  set archived_at = null
  where analysis_methods.code = restore_analysis_method.method_code;

  if not found then
    raise exception 'Método não encontrado.' using errcode = 'P0002';
  end if;
end;
$$;

-- The completion RPC and its grants are defined in 202612160002_derive_method_summaries.sql.
revoke all on function public.archive_analysis_method(text)
  from public, anon, authenticated;
revoke all on function public.restore_analysis_method(text)
  from public, anon, authenticated;
grant execute on function public.archive_analysis_method(text) to authenticated;
grant execute on function public.restore_analysis_method(text) to authenticated;
