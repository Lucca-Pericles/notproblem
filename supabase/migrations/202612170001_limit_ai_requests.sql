-- Um contador por conta. Não armazenamos perguntas ou respostas do modelo.
create table private.ai_usage (
  user_id uuid primary key references auth.users(id) on delete cascade,
  usage_day date not null,
  calls integer not null check (calls between 1 and 20)
);

revoke all on private.ai_usage from public, anon, authenticated;

create function public.reserve_ai_request()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  account uuid := auth.uid();
  today date := (now() at time zone 'America/Sao_Paulo')::date;
begin
  if account is null then
    return false;
  end if;

  -- O upsert serializa chamadas simultâneas do mesmo usuário.
  insert into private.ai_usage as counter (user_id, usage_day, calls)
  values (account, today, 1)
  on conflict (user_id) do update
    set usage_day = today,
        calls = case when counter.usage_day = today then counter.calls + 1 else 1 end
    where counter.usage_day <> today or counter.calls < 20;
  return found;
end;
$$;

revoke all on function public.reserve_ai_request() from public, anon;
grant execute on function public.reserve_ai_request() to authenticated;
