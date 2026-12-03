-- Allow every completed analysis method to feed the existing action workflow.
do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'method_applications_id_occurrence_id_key'
      and conrelid = 'public.method_applications'::regclass
  ) then
    alter table public.method_applications
      add constraint method_applications_id_occurrence_id_key
      unique (id, occurrence_id);
  end if;
end;
$$;

alter table public.action_plans
  drop constraint if exists action_plans_investigation_occurrence_fkey;
alter table public.action_plans
  alter column investigation_id drop not null;
alter table public.action_plans
  add column if not exists method_application_id uuid unique;
alter table public.action_plans
  add constraint action_plans_investigation_occurrence_fkey
  foreign key (investigation_id, occurrence_id)
  references public.five_why_investigations(id, occurrence_id)
  on delete cascade;
alter table public.action_plans
  add constraint action_plans_method_application_occurrence_fkey
  foreign key (method_application_id, occurrence_id)
  references public.method_applications(id, occurrence_id)
  on delete cascade;
alter table public.action_plans
  add constraint action_plans_exactly_one_analysis_source_check
  check (num_nonnulls(investigation_id, method_application_id) = 1);

grant insert (method_application_id)
  on table public.action_plans to authenticated;

drop policy if exists "action_plans_insert_own_completed_investigation"
  on public.action_plans;
drop policy if exists "action_plans_insert_own_completed_analysis"
  on public.action_plans;
create policy "action_plans_insert_own_completed_analysis"
on public.action_plans for insert to authenticated
with check (
  (select auth.uid()) = user_id and
  due_date >= (now() at time zone 'America/Sao_Paulo')::date and
  exists (
    select 1 from public.occurrences
    where occurrences.id = action_plans.occurrence_id
      and occurrences.user_id = (select auth.uid())
      and occurrences.status = 'investigating'
  ) and (
    (
      action_plans.investigation_id is not null and
      exists (
        select 1 from public.five_why_investigations
        where five_why_investigations.id = action_plans.investigation_id
          and five_why_investigations.occurrence_id = action_plans.occurrence_id
          and five_why_investigations.user_id = (select auth.uid())
          and five_why_investigations.status = 'completed'
      )
    ) or (
      action_plans.method_application_id is not null and
      exists (
        select 1 from public.method_applications
        where method_applications.id = action_plans.method_application_id
          and method_applications.occurrence_id = action_plans.occurrence_id
          and method_applications.user_id = (select auth.uid())
          and method_applications.status = 'completed'
          and method_applications.final_summary is not null
      )
    )
  )
);

create or replace function public.conclude_investigation(
  p_occurrence_id uuid
)
returns setof public.action_plans
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_plan public.action_plans%rowtype;
  v_investigation public.five_why_investigations%rowtype;
  v_method_application public.method_applications%rowtype;
  v_occurrence_status text;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;

  select * into v_plan
  from public.action_plans
  where occurrence_id = p_occurrence_id
    and user_id = v_user_id
  for update;

  if not found then
    raise exception 'Action plan not found' using errcode = '22023';
  end if;
  if v_plan.status = 'planned' then
    return next v_plan;
    return;
  end if;

  select status into v_occurrence_status
  from public.occurrences
  where id = p_occurrence_id
    and user_id = v_user_id
  for update;

  if not found or v_occurrence_status <> 'investigating' then
    raise exception 'Occurrence is not open for conclusion'
      using errcode = '22023';
  end if;

  if v_plan.investigation_id is not null then
    select * into v_investigation
    from public.five_why_investigations
    where id = v_plan.investigation_id
      and occurrence_id = p_occurrence_id
      and user_id = v_user_id
    for update;

    if not found
      or v_investigation.status <> 'completed'
      or v_investigation.finalized_at is not null
      or v_investigation.answer_1 is null
      or v_investigation.answer_2 is null
      or v_investigation.answer_3 is null
      or v_investigation.answer_4 is null
      or v_investigation.answer_5 is null
    then
      raise exception 'Five Whys investigation is incomplete'
        using errcode = '22023';
    end if;

    update public.five_why_investigations
    set finalized_at = now()
    where id = v_investigation.id
      and finalized_at is null;

    if not found then
      raise exception 'Investigation was concurrently concluded'
        using errcode = '40001';
    end if;
  elsif v_plan.method_application_id is not null then
    select * into v_method_application
    from public.method_applications
    where id = v_plan.method_application_id
      and occurrence_id = p_occurrence_id
      and user_id = v_user_id
    for update;

    if not found
      or v_method_application.status <> 'completed'
      or v_method_application.final_summary is null
    then
      raise exception 'Method application is incomplete'
        using errcode = '22023';
    end if;
  else
    raise exception 'Action plan has no analysis source'
      using errcode = '22023';
  end if;

  if char_length(trim(v_plan.probable_cause)) < 2
    or char_length(trim(v_plan.action)) < 2
    or char_length(trim(v_plan.responsible)) < 2
    or char_length(trim(v_plan.expected_result)) < 2
    or char_length(trim(v_plan.indicator)) < 2
    or v_plan.due_date < (now() at time zone 'America/Sao_Paulo')::date
  then
    raise exception 'Action plan is incomplete or expired'
      using errcode = '22023';
  end if;

  update public.action_plans
  set status = 'planned'
  where id = v_plan.id
    and status = 'draft'
  returning * into v_plan;

  update public.occurrences
  set status = 'action_planned'
  where id = p_occurrence_id
    and user_id = v_user_id
    and status = 'investigating';

  if not found then
    raise exception 'Occurrence could not be concluded'
      using errcode = '40001';
  end if;

  return next v_plan;
end;
$$;

revoke all on function public.conclude_investigation(uuid) from public, anon;
grant execute on function public.conclude_investigation(uuid) to authenticated;

-- Keep the learning generated by evaluate_action linked to the exact analysis.
do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'method_applications_id_user_id_key'
      and conrelid = 'public.method_applications'::regclass
  ) then
    alter table public.method_applications
      add constraint method_applications_id_user_id_key unique (id, user_id);
  end if;
end;
$$;

alter table public.learning_records
  add column if not exists method_application_id uuid;
alter table public.learning_records
  add constraint learning_records_method_application_owner_fkey
  foreign key (method_application_id, author_id)
  references public.method_applications(id, user_id)
  on delete cascade;
alter table public.learning_records
  drop constraint if exists learning_records_cycle_links_check;
alter table public.learning_records
  add constraint learning_records_cycle_links_check check (
    action_follow_up_id is null or (
      occurrence_id is not null and
      num_nonnulls(investigation_id, method_application_id) = 1
    )
  );

create index if not exists learning_records_method_application_id_idx
  on public.learning_records (method_application_id);

drop policy if exists "learning_records_insert_own"
  on public.learning_records;
create policy "learning_records_insert_own"
on public.learning_records for insert to authenticated
with check (
  (select auth.uid()) = author_id and
  action_follow_up_id is null and
  (
    occurrence_id is null or exists (
      select 1 from public.occurrences
      where occurrences.id = learning_records.occurrence_id
        and occurrences.user_id = (select auth.uid())
    )
  ) and
  (
    investigation_id is null or exists (
      select 1 from public.five_why_investigations
      where five_why_investigations.id = learning_records.investigation_id
        and five_why_investigations.user_id = (select auth.uid())
    )
  ) and
  (
    method_application_id is null or exists (
      select 1 from public.method_applications
      where method_applications.id = learning_records.method_application_id
        and method_applications.user_id = (select auth.uid())
    )
  )
);

create or replace function public.evaluate_action(
  p_follow_up_id uuid,
  p_observed_result text,
  p_outcome text,
  p_lesson_learned text
)
returns setof public.action_follow_ups
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_result text := btrim(p_observed_result);
  v_lesson text := btrim(p_lesson_learned);
  v_follow_up public.action_follow_ups%rowtype;
  v_plan public.action_plans%rowtype;
  v_occurrence public.occurrences%rowtype;
  v_investigation public.five_why_investigations%rowtype;
  v_method_application public.method_applications%rowtype;
  v_method_used text;
begin
  if v_user_id is null then
    raise exception 'Autenticação obrigatória.' using errcode = '42501';
  end if;
  if v_result is null or char_length(v_result) not between 2 and 4000 then
    raise exception 'Resultado observado inválido.' using errcode = '22023';
  end if;
  if p_outcome is null or
     p_outcome not in ('worked', 'partially_worked', 'did_not_work') then
    raise exception 'Classificação do resultado inválida.' using errcode = '22023';
  end if;
  if v_lesson is null or char_length(v_lesson) not between 8 and 4000 then
    raise exception 'Aprendizado inválido.' using errcode = '22023';
  end if;

  select * into v_follow_up
  from public.action_follow_ups
  where id = p_follow_up_id
    and user_id = v_user_id
  for update;

  if not found then
    raise exception 'Acompanhamento não encontrado.' using errcode = '42501';
  end if;
  if v_follow_up.status = 'completed' and exists (
    select 1 from public.learning_records
    where action_follow_up_id = v_follow_up.id
      and author_id = v_user_id
  ) then
    raise exception 'A ação já foi avaliada.' using errcode = '23514';
  end if;
  if v_follow_up.status = 'completed' and (
    v_follow_up.observed_result is distinct from v_result or
    v_follow_up.outcome is distinct from p_outcome
  ) then
    raise exception 'O resultado de uma ação concluída não pode ser alterado.'
      using errcode = '23514';
  end if;

  select * into v_plan
  from public.action_plans
  where id = v_follow_up.action_plan_id
    and occurrence_id = v_follow_up.occurrence_id
    and user_id = v_user_id
    and status = 'planned';
  if not found then
    raise exception 'Plano de ação inválido.' using errcode = '23514';
  end if;

  select * into v_occurrence
  from public.occurrences
  where id = v_follow_up.occurrence_id
    and user_id = v_user_id
    and status in ('action_planned', 'completed')
  for update;
  if not found then
    raise exception 'Ocorrência indisponível para avaliação.' using errcode = '23514';
  end if;

  if v_plan.investigation_id is not null then
    select * into v_investigation
    from public.five_why_investigations
    where id = v_plan.investigation_id
      and occurrence_id = v_occurrence.id
      and user_id = v_user_id
      and status = 'completed';
    if not found then
      raise exception 'Investigação incompleta.' using errcode = '23514';
    end if;
    v_method_used := '5 Porquês';
  elsif v_plan.method_application_id is not null then
    select application.*
    into v_method_application
    from public.method_applications as application
    where application.id = v_plan.method_application_id
      and application.occurrence_id = v_occurrence.id
      and application.user_id = v_user_id
      and application.status = 'completed'
      and application.final_summary is not null;
    if not found then
      raise exception 'Aplicação do método incompleta.' using errcode = '23514';
    end if;
    select title into v_method_used
    from public.analysis_methods
    where code = v_method_application.method_code;
    if not found then
      raise exception 'Método da aplicação não encontrado.' using errcode = '23514';
    end if;
  else
    raise exception 'Plano sem origem de análise.' using errcode = '23514';
  end if;

  if v_follow_up.status <> 'completed' then
    update public.action_follow_ups
    set status = 'completed',
        observed_result = v_result,
        outcome = p_outcome
    where id = v_follow_up.id
      and user_id = v_user_id
    returning * into v_follow_up;
  end if;

  insert into public.learning_records (
    author_id,
    title,
    context_summary,
    lesson_learned,
    occurrence_id,
    investigation_id,
    method_application_id,
    action_follow_up_id,
    method_used,
    action_taken,
    tags
  ) values (
    v_user_id,
    v_occurrence.title,
    v_occurrence.context,
    v_lesson,
    v_occurrence.id,
    v_investigation.id,
    v_method_application.id,
    v_follow_up.id,
    v_method_used,
    v_plan.action,
    array['acao-avaliada']::text[]
  );

  update public.occurrences
  set status = 'completed'
  where id = v_occurrence.id
    and user_id = v_user_id
    and status = 'action_planned';

  return next v_follow_up;
end;
$$;

revoke all on function public.evaluate_action(uuid, text, text, text)
  from public, anon, authenticated;
grant execute on function public.evaluate_action(uuid, text, text, text)
  to authenticated;
