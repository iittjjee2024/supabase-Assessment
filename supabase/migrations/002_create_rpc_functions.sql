-- Create RPC function to log user login
create or replace function public.log_user_login(
  p_user_id uuid,
  p_email text,
  p_provider text,
  p_ip_address text default null,
  p_user_agent text default null
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_login_id bigint;
begin
  -- Insert login log
  insert into public.login_logs (user_id, email, provider, ip_address, user_agent, status)
  values (p_user_id, p_email, p_provider, p_ip_address, p_user_agent, 'success')
  returning id into v_login_id;

  -- Update user profile
  update public.user_profiles
  set 
    last_login = now(),
    login_count = login_count + 1,
    updated_at = now()
  where id = p_user_id;

  -- If no profile exists, create one
  if not found then
    insert into public.user_profiles (id, full_name, login_count, last_login)
    values (p_user_id, split_part(p_email, '@', 1), 1, now());
  end if;

  return json_build_object(
    'success', true,
    'login_id', v_login_id,
    'message', 'Login logged successfully'
  );
exception when others then
  return json_build_object(
    'success', false,
    'message', SQLERRM
  );
end;
$$;

-- Create RPC function to get user login history
create or replace function public.get_login_history(
  p_user_id uuid default null,
  p_limit integer default 50,
  p_offset integer default 0
)
returns table (
  id bigint,
  user_id uuid,
  email text,
  provider text,
  login_timestamp timestamp with time zone,
  ip_address text,
  user_agent text,
  created_at timestamp with time zone
)
language plpgsql
security definer
set search_path = public
as $$
begin
  return query
  select
    login_logs.id,
    login_logs.user_id,
    login_logs.email,
    login_logs.provider,
    login_logs.login_timestamp,
    login_logs.ip_address,
    login_logs.user_agent,
    login_logs.created_at
  from public.login_logs
  where (p_user_id is null or login_logs.user_id = p_user_id)
    and (auth.uid() = p_user_id or auth.uid() = login_logs.user_id or auth.role() = 'service_role')
  order by login_logs.login_timestamp desc
  limit p_limit offset p_offset;
end;
$$;

-- Create RPC function to get all user logins (admin/service role only)
create or replace function public.get_all_logins(
  p_limit integer default 100,
  p_offset integer default 0
)
returns table (
  id bigint,
  user_id uuid,
  email text,
  provider text,
  login_timestamp timestamp with time zone,
  ip_address text,
  user_agent text,
  created_at timestamp with time zone
)
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Only allow service_role or authenticated users viewing aggregate stats
  if auth.role() != 'service_role' then
    raise exception 'Unauthorized';
  end if;

  return query
  select
    login_logs.id,
    login_logs.user_id,
    login_logs.email,
    login_logs.provider,
    login_logs.login_timestamp,
    login_logs.ip_address,
    login_logs.user_agent,
    login_logs.created_at
  from public.login_logs
  order by login_logs.login_timestamp desc
  limit p_limit offset p_offset;
end;
$$;

-- Create RPC function to get user login statistics
create or replace function public.get_login_statistics(p_user_id uuid)
returns table (
  total_logins integer,
  unique_providers text[],
  last_login timestamp with time zone,
  logins_today integer,
  logins_this_week integer,
  logins_this_month integer
)
language plpgsql
security definer
set search_path = public
as $$
begin
  return query
  select
    coalesce(count(*)::integer, 0) as total_logins,
    array_agg(distinct provider) as unique_providers,
    max(login_timestamp) as last_login,
    count(*)::integer filter (where login_timestamp >= now()::date) as logins_today,
    count(*)::integer filter (where login_timestamp >= (now()::date - interval '7 days')) as logins_this_week,
    count(*)::integer filter (where login_timestamp >= date_trunc('month', now())) as logins_this_month
  from public.login_logs
  where user_id = p_user_id
    and auth.uid() = p_user_id;
end;
$$;
