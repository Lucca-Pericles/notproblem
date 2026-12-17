-- Run with psql -v ON_ERROR_STOP=1 on a migrated local Supabase database.
begin;

select set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
insert into auth.users (id) values (auth.uid());
set local role authenticated;

do $$
declare
  occurrence uuid;
  draft uuid;
  sample record;
  invalid jsonb;
  forged constant jsonb := '{"text":"Recomendação: A","extra":true}';
begin
  insert into public.occurrences (title, project, occurred_on, context, impact)
  values ('Resumos', 'Teste', current_date, 'Contexto', 'Impacto')
  returning id into occurrence;

  for sample in
    select * from (values
      ('pdca', '{
        "plan":" Planejar ", "do":"Executar", "check":"Medir", "act":"Ajustar"
      }'::jsonb, E'Plan: Planejar\nDo: Executar\nCheck: Medir\nAct: Ajustar'),
      ('ishikawa', '{
        "problem":"Atraso", "prioritizedCause":"Falta de revisão",
        "causes":{
          "environment":[], "processes":["Falta de revisão","Retrabalho"],
          "people":["Equipe reduzida"], "machines":[], "materials":[], "measurements":[]
        }
      }'::jsonb, concat_ws(E'\n',
        'Problema: Atraso', 'Pessoas: Equipe reduzida',
        'Processos: Falta de revisão, Retrabalho', 'Máquinas: Nenhuma causa registrada',
        'Materiais: Nenhuma causa registrada', 'Medidas: Nenhuma causa registrada',
        'Ambiente: Nenhuma causa registrada', 'Causa priorizada: Falta de revisão')),
      -- Rank before rounding. Equal scores keep their original order.
      ('prioritization_matrix', '{
        "criteria":[{"name":"Valor","weight":3}],
        "alternatives":[
          {"name":"A","scores":{"Valor":7.001}},
          {"name":"C","scores":{"Valor":7.002}},
          {"name":"B","scores":{"Valor":7.002}}
        ]
      }'::jsonb, E'Critérios: Valor (peso 3.00)\n1º C: 7.00\n2º B: 7.00\n3º A: 7.00\nRecomendação: C')
    ) as cases(method, answers, expected)
  loop
    begin
      insert into public.method_applications (
        occurrence_id, method_code, status, answers, final_summary
      ) values (occurrence, sample.method, 'completed', sample.answers, forged);
      raise exception 'Conclusão direta aceita para %', sample.method;
    exception when insufficient_privilege then
      null;
    end;
    begin
      insert into public.method_applications (occurrence_id, method_code, final_summary)
      values (occurrence, sample.method, forged);
      raise exception 'Resumo em rascunho aceito para %', sample.method;
    exception when insufficient_privilege then
      null;
    end;

    insert into public.method_applications (occurrence_id, method_code)
    values (occurrence, sample.method) returning id into draft;
    if sample.method = 'pdca' then
      for invalid in values
        (sample.answers - 'check'),
        (jsonb_set(sample.answers, '{act}', 'false')),
        (jsonb_build_object('plan', repeat('a', 4000), 'do', repeat('b', 4000),
                            'check', repeat('c', 4000), 'act', repeat('d', 4000)))
      loop
        begin
          perform public.complete_method_application(draft, invalid, forged);
          raise exception 'PDCA inválido ou com resumo acima do limite foi aceito';
        exception when sqlstate '22023' then
          null;
        end;
      end loop;
    elsif sample.method = 'ishikawa' then
      begin
        perform public.complete_method_application(
          draft, jsonb_set(sample.answers, '{prioritizedCause}', '"Outra causa"'), forged
        );
        raise exception 'Causa não registrada aceita';
      exception when sqlstate '22023' then
        null;
      end;
    end if;

    perform public.complete_method_application(draft, sample.answers, forged);
    if not exists (
      select 1 from public.method_applications
      where id = draft and status = 'completed' and answers = sample.answers
        and final_summary = jsonb_build_object('text', sample.expected)
    ) then
      raise exception 'Resumo incorreto para %', sample.method;
    end if;
  end loop;
end;
$$;

rollback;
