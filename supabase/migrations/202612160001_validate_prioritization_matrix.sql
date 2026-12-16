-- Upgrade installations that already applied the catalog migration.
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

-- Only the completion RPC validates the entire matrix. Keep drafts editable.
create policy "prioritization_matrix_insert_draft_only"
on public.method_applications as restrictive for insert to authenticated
with check (method_code <> 'prioritization_matrix' or status = 'draft');
