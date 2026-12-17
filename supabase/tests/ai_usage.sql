-- Executar em um Supabase local migrado com psql -v ON_ERROR_STOP=1.
begin;

select set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
insert into auth.users (id) values (auth.uid());
set local role authenticated;

do $$
begin
  for i in 1..20 loop
    if not public.reserve_ai_request() then
      raise exception 'Reserva % rejeitada', i;
    end if;
  end loop;
  if public.reserve_ai_request() then
    raise exception 'Cota diária ignorada';
  end if;
end;
$$;

reset role;
update private.ai_usage set usage_day = usage_day - 1 where user_id = auth.uid();
set local role authenticated;
do $$
begin
  if not public.reserve_ai_request() then
    raise exception 'Cota não foi renovada';
  end if;
end;
$$;

reset role;
select set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
insert into auth.users (id) values (auth.uid());
set local role authenticated;
do $$
begin
  if not public.reserve_ai_request() then
    raise exception 'Cotas de contas diferentes interferem entre si';
  end if;
  if has_function_privilege('anon', 'public.reserve_ai_request()', 'EXECUTE') then
    raise exception 'Acesso anônimo indevido';
  end if;
end;
$$;
rollback;
