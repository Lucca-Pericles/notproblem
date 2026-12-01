-- SYN-23: evaluate an action and register its learning atomically.
alter table public.occurrences
  add constraint occurrences_id_user_id_key unique (id, user_id);

alter table public.five_why_investigations
  add constraint five_why_investigations_id_user_id_key unique (id, user_id);

alter table public.learning_records
  add column occurrence_id uuid,
  add column investigation_id uuid,
  add column action_follow_up_id uuid;

alter table public.learning_records
  add constraint learning_records_occurrence_owner_fkey
    foreign key (occurrence_id, author_id)
    references public.occurrences(id, user_id)
    on delete cascade,
  add constraint learning_records_investigation_owner_fkey
    foreign key (investigation_id, author_id)
    references public.five_why_investigations(id, user_id)
    on delete cascade,
  add constraint learning_records_follow_up_owner_fkey
    foreign key (action_follow_up_id, author_id)
    references public.action_follow_ups(id, user_id)
    on delete cascade,
  add constraint learning_records_action_follow_up_id_key
    unique (action_follow_up_id),
  add constraint learning_records_cycle_links_check check (
    action_follow_up_id is null or
    (occurrence_id is not null and investigation_id is not null)
  );

create index learning_records_occurrence_id_idx
  on public.learning_records (occurrence_id);
create index learning_records_investigation_id_idx
  on public.learning_records (investigation_id);

drop policy if exists "Authenticated users can read learning records"
  on public.learning_records;
drop policy if exists "Authenticated users can insert their own learning records"
  on public.learning_records;
drop policy if exists "Authors can update their own learning records"
  on public.learning_records;

create policy "learning_records_select_own"
on public.learning_records for select to authenticated
using ((select auth.uid()) = author_id);

create policy "learning_records_insert_own"
on public.learning_records for insert to authenticated
with check (
  (select auth.uid()) = author_id and
  -- Learning tied to an evaluated action is created only by evaluate_action.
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
  )
);

create policy "learning_records_update_own"
on public.learning_records for update to authenticated
using (
  (select auth.uid()) = author_id and
  action_follow_up_id is null
)
with check (
  (select auth.uid()) = author_id and
  action_follow_up_id is null
);

-- Direct updates can save progress, but only the RPC may conclude an action.
drop policy if exists "action_follow_ups_update_own_planned_action"
  on public.action_follow_ups;
create policy "action_follow_ups_update_own_planned_action"
on public.action_follow_ups for update to authenticated
using (
  (select auth.uid()) = user_id and
  status <> 'completed' and
  exists (
    select 1
    from public.action_plans
    where action_plans.id = action_follow_ups.action_plan_id
      and action_plans.occurrence_id = action_follow_ups.occurrence_id
      and action_plans.user_id = (select auth.uid())
      and action_plans.status = 'planned'
  )
)
with check (
  (select auth.uid()) = user_id and
  status <> 'completed' and
  outcome is null and
  exists (
    select 1
    from public.action_plans
    where action_plans.id = action_follow_ups.action_plan_id
      and action_plans.occurrence_id = action_follow_ups.occurrence_id
      and action_plans.user_id = (select auth.uid())
      and action_plans.status = 'planned'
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

  select *
  into v_follow_up
  from public.action_follow_ups
  where id = p_follow_up_id
    and user_id = v_user_id
  for update;

  if not found then
    raise exception 'Acompanhamento não encontrado.' using errcode = '42501';
  end if;
  if v_follow_up.status = 'completed' and exists (
    select 1
    from public.learning_records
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

  select *
  into v_plan
  from public.action_plans
  where id = v_follow_up.action_plan_id
    and occurrence_id = v_follow_up.occurrence_id
    and user_id = v_user_id
    and status = 'planned';
  if not found then
    raise exception 'Plano de ação inválido.' using errcode = '23514';
  end if;

  select *
  into v_occurrence
  from public.occurrences
  where id = v_follow_up.occurrence_id
    and user_id = v_user_id
    and status in ('action_planned', 'completed')
  for update;
  if not found then
    raise exception 'Ocorrência indisponível para avaliação.' using errcode = '23514';
  end if;

  select *
  into v_investigation
  from public.five_why_investigations
  where id = v_plan.investigation_id
    and occurrence_id = v_occurrence.id
    and user_id = v_user_id
    and status = 'completed';
  if not found then
    raise exception 'Investigação incompleta.' using errcode = '23514';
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
    v_follow_up.id,
    '5 Porquês',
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
