-- Existing clients send application_summary. Only validated answers determine
-- what is returned and persisted, including the recommendation.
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
  priority_matches boolean := false;
  category_causes text[];
  summary_text text;
  generated_summary jsonb;
  criteria_labels text[] := '{}';
  total_weight numeric := 0;
  weighted_sum numeric;
  weighted_sums numeric[] := '{}';
  ranked record;
  place integer := 0;
  recommendation text;
begin
  if jsonb_typeof(application_answers) is distinct from 'object' or
     octet_length(application_answers::text) > 65536 then
    raise exception 'Respostas inválidas ou acima do limite.'
      using errcode = '22023';
  end if;
  if jsonb_typeof(application_summary) is distinct from 'object' or
     jsonb_typeof(application_summary -> 'text') is distinct from 'string' or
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
    if jsonb_typeof(application_answers -> 'problem') is distinct from 'string' or
       jsonb_typeof(application_answers -> 'prioritizedCause') is distinct from 'string' or
       char_length(trim(application_answers ->> 'problem'))
         not between 2 and 4000 or
       jsonb_typeof(application_answers -> 'causes') is distinct from 'object' then
      raise exception 'Ishikawa exige problema e causas válidas.'
        using errcode = '22023';
    end if;
    prioritized_cause := trim(application_answers ->> 'prioritizedCause');
    summary_text := 'Problema: ' || trim(application_answers ->> 'problem');
    if (select count(*) from jsonb_object_keys(application_answers -> 'causes')) <> 6 then
      raise exception 'Ishikawa exige as seis categorias cadastradas.'
        using errcode = '22023';
    end if;
    for category in
      select label, application_answers -> 'causes' -> code as causes
      from (values
        (1, 'people', 'Pessoas'), (2, 'processes', 'Processos'),
        (3, 'machines', 'Máquinas'), (4, 'materials', 'Materiais'),
        (5, 'measurements', 'Medidas'), (6, 'environment', 'Ambiente')
      ) as categories(sequence_number, code, label)
      order by sequence_number
    loop
      if jsonb_typeof(category.causes) is distinct from 'array' then
        raise exception 'As categorias de Ishikawa devem conter listas.'
          using errcode = '22023';
      end if;
      category_causes := '{}';
      for cause in select value from jsonb_array_elements(category.causes)
      loop
        if jsonb_typeof(cause) <> 'string' or
           char_length(trim(cause #>> '{}')) not between 1 and 4000 then
          raise exception 'Causa de Ishikawa inválida.' using errcode = '22023';
        end if;
        category_causes := array_append(category_causes, trim(cause #>> '{}'));
        if trim(cause #>> '{}') = prioritized_cause then
          priority_matches := true;
        end if;
      end loop;
      summary_text := summary_text || E'\n' || category.label || ': ' ||
        case when cardinality(category_causes) = 0 then 'Nenhuma causa registrada'
             else array_to_string(category_causes, ', ') end;
    end loop;
    if not priority_matches then
      raise exception 'Ishikawa exige uma causa registrada e priorizada.'
        using errcode = '22023';
    end if;
    summary_text := summary_text || E'\nCausa priorizada: ' || prioritized_cause;
  elsif target.method_code = 'pdca' then
    if exists (
      select 1 from unnest(array['plan', 'do', 'check', 'act']) as steps(step)
      where jsonb_typeof(application_answers -> step) is distinct from 'string'
         or char_length(trim(application_answers ->> step)) not between 2 and 4000
    ) then
      raise exception 'PDCA exige Plan, Do, Check e Act válidos.'
        using errcode = '22023';
    end if;
    summary_text := format(E'Plan: %s\nDo: %s\nCheck: %s\nAct: %s',
      trim(application_answers ->> 'plan'), trim(application_answers ->> 'do'),
      trim(application_answers ->> 'check'), trim(application_answers ->> 'act'));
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
         (criterion ->> 'name') ~ E'[\r\n]' or
         jsonb_typeof(criterion -> 'weight') is distinct from 'number' or
         (criterion ->> 'weight')::numeric <= 0 then
        raise exception 'Critério ou peso inválido.' using errcode = '22023';
      end if;
      total_weight := total_weight + (criterion ->> 'weight')::numeric;
      criteria_labels := array_append(criteria_labels, format('%s (peso %s)',
        trim(criterion ->> 'name'), round((criterion ->> 'weight')::numeric, 2)));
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
         (alternative ->> 'name') ~ E'[\r\n]' or
         jsonb_typeof(alternative -> 'scores') is distinct from 'object' then
        raise exception 'Alternativa inválida.' using errcode = '22023';
      end if;
      weighted_sum := 0;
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
        weighted_sum := weighted_sum +
          (alternative -> 'scores' ->> (criterion ->> 'name'))::numeric *
          (criterion ->> 'weight')::numeric;
      end loop;
      weighted_sums := array_append(weighted_sums, weighted_sum);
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

    -- All alternatives share a denominator. Rank exact sums before rounding.
    summary_text := 'Critérios: ' || array_to_string(criteria_labels, ', ');
    for ranked in
      select trim(item ->> 'name') as name, weighted_sums[pos] as total
      from jsonb_array_elements(application_answers -> 'alternatives')
        with ordinality as alternatives(item, pos)
      order by total desc, pos
    loop
      place := place + 1;
      if place = 1 then
        recommendation := ranked.name;
      end if;
      summary_text := summary_text || format(E'\n%sº %s: %s',
        place, ranked.name, round(ranked.total / total_weight, 2));
    end loop;
    summary_text := summary_text || E'\nRecomendação: ' || recommendation;
  else
    raise exception 'Método sem fluxo de conclusão cadastrado.'
      using errcode = '22023';
  end if;

  generated_summary := jsonb_build_object('text', summary_text);
  if summary_text is null or char_length(summary_text) not between 2 and 16000 or
     octet_length(generated_summary::text) > 16384 then
    raise exception 'Resumo final inválido ou acima do limite.' using errcode = '22023';
  end if;

  update public.method_applications
  set answers = application_answers,
      final_summary = generated_summary,
      status = 'completed'
  where id = target.id
  returning * into target;
  return target;
end;
$$;

revoke all on function public.complete_method_application(uuid, jsonb, jsonb)
  from public, anon, authenticated;
grant execute on function public.complete_method_application(uuid, jsonb, jsonb)
  to authenticated;

-- No method may bypass the RPC by supplying a completed row or a draft summary.
drop policy if exists "prioritization_matrix_insert_draft_only" on public.method_applications;
create policy "method_applications_insert_draft_only"
on public.method_applications as restrictive for insert to authenticated
with check (status = 'draft' and final_summary is null);
