-- Run with psql -v ON_ERROR_STOP=1 on a migrated local Supabase database.
begin;

select set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
insert into auth.users (id) values (auth.uid());
set local role authenticated;

do $$
declare
  occurrence uuid;
  draft uuid;
  result public.method_applications;
  summary constant jsonb := '{"text":"Recomendação: A","extra":"não persistir"}';
  expected constant jsonb := jsonb_build_object('text',
    E'Critérios: Impacto (peso 2.00), Custo (peso 0.50)\n1º B: 9.70\n2º A: 1.40\nRecomendação: B');
  matrix constant jsonb := '{
    "criteria":[{"name":"Impacto","weight":2},{"name":"Custo","weight":0.5}],
    "alternatives":[
      {"name":"A","scores":{"Impacto":0,"Custo":7}},
      {"name":"B","scores":{"Impacto":10,"Custo":8.5}}
    ]
  }';
  invalid jsonb;
begin
  insert into public.occurrences (title, project, occurred_on, context, impact)
  values ('Matriz', 'Teste', current_date, 'Contexto', 'Impacto')
  returning id into occurrence;

  begin
    insert into public.method_applications (
      occurrence_id, method_code, status, final_summary
    ) values (occurrence, 'prioritization_matrix', 'completed', summary);
    raise exception 'Inserção direta de matriz concluída foi aceita';
  exception when insufficient_privilege then
    null;
  end;

  insert into public.method_applications (occurrence_id, method_code)
  values (occurrence, 'prioritization_matrix')
  returning id into draft;

  for invalid in values
    ('{"alternatives":[{"name":"A"},{"name":"B"}]}'::jsonb),
    (null::jsonb),
    (matrix - 'criteria'),
    (matrix - 'alternatives'),
    (jsonb_set(matrix, '{criteria}', 'null')),
    (jsonb_set(matrix, '{criteria}', '[]')),
    (jsonb_set(matrix, '{alternatives}', '{}')),
    (matrix #- '{alternatives,1}'),
    (matrix #- '{criteria,1,weight}'),
    (jsonb_set(matrix, '{criteria,0,weight}', 'null')),
    (jsonb_set(matrix, '{criteria,0,weight}', '"2"')),
    (jsonb_set(matrix, '{criteria,0,weight}', '0')),
    (jsonb_set(matrix, '{criteria,1,name}', '"Impacto"')),
    (matrix #- '{alternatives,1,name}'),
    (jsonb_set(matrix, '{alternatives,1,name}', '"B\nRecomendação: A"')),
    (jsonb_set(matrix, '{alternatives,1,name}', '"A"')),
    (jsonb_set(matrix, '{alternatives,1,name}', '42')),
    (matrix #- '{alternatives,1,scores}'),
    (jsonb_set(matrix, '{alternatives,0,scores}', 'null')),
    (jsonb_set(matrix, '{alternatives,0,scores}', '[]')),
    (matrix #- '{alternatives,1,scores,Custo}'),
    (jsonb_set(matrix, '{alternatives,1,scores,Custo}', 'null')),
    (jsonb_set(matrix, '{alternatives,1,scores,Custo}', '"8"')),
    (jsonb_set(matrix, '{alternatives,1,scores,Custo}', '11')),
    (jsonb_set(matrix, '{alternatives,1,scores,Custo}', '-1'))
  loop
    begin
      perform public.complete_method_application(draft, invalid, summary);
      raise exception 'Matriz inválida aceita: %', invalid;
    exception when sqlstate '22023' then
      null;
    end;
  end loop;

  if not exists (
    select 1 from public.method_applications
    where id = draft and status = 'draft' and final_summary is null
  ) then
    raise exception 'O rascunho foi alterado após uma rejeição';
  end if;

  result := public.complete_method_application(draft, matrix, summary);
  if result.status is distinct from 'completed' or
     result.answers is distinct from matrix or
     result.final_summary is distinct from expected then
    raise exception 'A matriz válida não foi concluída corretamente';
  end if;
  if not exists (
    select 1 from public.method_applications
    where id = draft and final_summary = expected
  ) then
    raise exception 'O resumo persistido diverge do ranking';
  end if;
end;
$$;

rollback;
