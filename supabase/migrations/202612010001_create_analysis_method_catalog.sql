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

create or replace function public.complete_method_application(
  application_id uuid,
  application_answers jsonb,
  application_summary jsonb
)
returns public.method_applications
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.method_applications;
  category record;
  cause jsonb;
  criterion jsonb;
  alternative jsonb;
  prioritized_cause text;
  has_cause boolean := false;
  priority_matches boolean := false;
begin
  if jsonb_typeof(application_answers) is distinct from 'object' or
     octet_length(application_answers::text) > 65536 then
    raise exception 'Respostas inválidas ou acima do limite.'
      using errcode = '22023';
  end if;
  if jsonb_typeof(application_summary) <> 'object' or
     octet_length(application_summary::text) > 16384 or
     char_length(trim(coalesce(application_summary ->> 'text', '')))
       not between 2 and 16000 then
    raise exception 'Resumo final inválido.' using errcode = '22023';
  end if;

  select * into target
  from public.method_applications
  where id = application_id
    and user_id = (select auth.uid())
    and status = 'draft'
  for update;

  if not found then
    raise exception 'Aplicação não encontrada ou já concluída.'
      using errcode = 'P0002';
  end if;

  if target.method_code = 'ishikawa' then
    if char_length(trim(coalesce(application_answers ->> 'problem', '')))
         not between 2 and 4000 or
       jsonb_typeof(application_answers -> 'causes') <> 'object' then
      raise exception 'Ishikawa exige problema e causas válidas.'
        using errcode = '22023';
    end if;
    prioritized_cause := trim(
      coalesce(application_answers ->> 'prioritizedCause', '')
    );
    if not ((application_answers -> 'causes') ?&
      array['people', 'processes', 'machines', 'materials', 'measurements', 'environment']) or
      (select count(*) from jsonb_object_keys(application_answers -> 'causes')) <> 6 then
      raise exception 'Ishikawa exige as seis categorias cadastradas.'
        using errcode = '22023';
    end if;
    for category in
      select key, value
      from jsonb_each(application_answers -> 'causes')
    loop
      if jsonb_typeof(category.value) <> 'array' then
        raise exception 'As categorias de Ishikawa devem conter listas.'
          using errcode = '22023';
      end if;
      for cause in select value from jsonb_array_elements(category.value)
      loop
        if jsonb_typeof(cause) <> 'string' or
           char_length(trim(cause #>> '{}')) not between 1 and 4000 then
          raise exception 'Causa de Ishikawa inválida.' using errcode = '22023';
        end if;
        has_cause := true;
        if trim(cause #>> '{}') = prioritized_cause then
          priority_matches := true;
        end if;
      end loop;
    end loop;
    if not has_cause or prioritized_cause = '' or not priority_matches then
      raise exception 'Ishikawa exige uma causa registrada e priorizada.'
        using errcode = '22023';
    end if;
  elsif target.method_code = 'pdca' then
    if char_length(trim(coalesce(application_answers ->> 'plan', '')))
         not between 2 and 4000 or
       char_length(trim(coalesce(application_answers ->> 'do', '')))
         not between 2 and 4000 or
       char_length(trim(coalesce(application_answers ->> 'check', '')))
         not between 2 and 4000 or
       char_length(trim(coalesce(application_answers ->> 'act', '')))
         not between 2 and 4000 then
      raise exception 'PDCA exige Plan, Do, Check e Act válidos.'
        using errcode = '22023';
    end if;
  elsif target.method_code = 'prioritization_matrix' then
    if jsonb_typeof(application_answers -> 'criteria') is distinct from 'array' or
       jsonb_typeof(application_answers -> 'alternatives') is distinct from 'array' then
      raise exception 'Critérios e alternativas devem ser listas.'
        using errcode = '22023';
    end if;
    if jsonb_array_length(application_answers -> 'criteria') < 1 or
       jsonb_array_length(application_answers -> 'alternatives') < 2 then
      raise exception 'Matriz exige critérios e ao menos duas alternativas.'
        using errcode = '22023';
    end if;
    for criterion in
      select value from jsonb_array_elements(application_answers -> 'criteria')
    loop
      if jsonb_typeof(criterion) is distinct from 'object' or
         jsonb_typeof(criterion -> 'name') is distinct from 'string' or
         trim(criterion ->> 'name') = '' or
         jsonb_typeof(criterion -> 'weight') is distinct from 'number' or
         (criterion ->> 'weight')::numeric <= 0 then
        raise exception 'Critério ou peso inválido.' using errcode = '22023';
      end if;
    end loop;
    if exists (
      select 1
      from jsonb_array_elements(application_answers -> 'criteria') item
      group by trim(item ->> 'name')
      having count(*) > 1
    ) then
      raise exception 'Os nomes dos critérios devem ser únicos.'
        using errcode = '22023';
    end if;
    for alternative in
      select value
      from jsonb_array_elements(application_answers -> 'alternatives')
    loop
      if jsonb_typeof(alternative) is distinct from 'object' or
         jsonb_typeof(alternative -> 'name') is distinct from 'string' or
         trim(alternative ->> 'name') = '' or
         jsonb_typeof(alternative -> 'scores') is distinct from 'object' then
        raise exception 'Alternativa inválida.' using errcode = '22023';
      end if;
      for criterion in
        select value
        from jsonb_array_elements(application_answers -> 'criteria')
      loop
        if jsonb_typeof(
             alternative -> 'scores' -> (criterion ->> 'name')
           ) is distinct from 'number' or
           (alternative -> 'scores' ->> (criterion ->> 'name'))::numeric
             not between 0 and 10 then
          raise exception 'Notas da matriz devem estar entre zero e dez.'
            using errcode = '22023';
        end if;
      end loop;
    end loop;
    if exists (
      select 1
      from jsonb_array_elements(application_answers -> 'alternatives') item
      group by trim(item ->> 'name')
      having count(*) > 1
    ) then
      raise exception 'Os nomes das alternativas devem ser únicos.'
        using errcode = '22023';
    end if;
  else
    raise exception 'Método sem fluxo de conclusão cadastrado.'
      using errcode = '22023';
  end if;

  update public.method_applications
  set answers = application_answers,
      final_summary = application_summary,
      status = 'completed'
  where id = target.id
  returning * into target;
  return target;
end;
$$;

revoke all on function public.archive_analysis_method(text)
  from public, anon, authenticated;
revoke all on function public.restore_analysis_method(text)
  from public, anon, authenticated;
revoke all on function public.complete_method_application(uuid, jsonb, jsonb)
  from public, anon, authenticated;
grant execute on function public.archive_analysis_method(text) to authenticated;
grant execute on function public.restore_analysis_method(text) to authenticated;
grant execute on function public.complete_method_application(uuid, jsonb, jsonb)
  to authenticated;
