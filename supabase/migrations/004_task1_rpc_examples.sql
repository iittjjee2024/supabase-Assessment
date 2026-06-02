-- Task 1: RPC (Remote Procedure Call) Examples
-- Demonstrates various RPC patterns for complex business logic

-- 1. BASIC RPC: Simple calculation or data transformation
create or replace function public.calculate_login_metrics(p_user_id uuid)
returns table (
  total_logins bigint,
  avg_logins_per_day numeric,
  first_login timestamp with time zone,
  most_used_provider text
)
language plpgsql
security definer
set search_path = public
as $$
begin
  return query
  select
    count(*) as total_logins,
    count(*)::numeric / greatest(
      extract(day from (max(login_timestamp) - min(login_timestamp)))::numeric + 1,
      1
    ) as avg_logins_per_day,
    min(login_timestamp) as first_login,
    mode() within group (order by provider) as most_used_provider
  from public.login_logs
  where user_id = p_user_id
    and (auth.uid() = p_user_id or auth.role() = 'service_role');
end;
$$;

-- 2. TRANSACTIONAL RPC: Multiple operations in one call
create or replace function public.create_team_with_member(
  p_team_name text,
  p_team_description text default null
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_team_id bigint;
  v_user_id uuid;
begin
  v_user_id := auth.uid();
  
  if v_user_id is null then
    raise exception 'User must be authenticated';
  end if;

  -- Create team
  insert into public.team_members (team_id, user_id, role)
  select nextval('public.team_members_id_seq'::regclass), v_user_id, 'owner'
  returning team_id into v_team_id;

  return json_build_object(
    'success', true,
    'team_id', v_team_id,
    'role', 'owner',
    'message', 'Team created successfully'
  );
exception when others then
  return json_build_object(
    'success', false,
    'message', SQLERRM
  );
end;
$$;

-- 3. STATISTICAL RPC: Complex analytics
create or replace function public.get_security_metrics(
  p_user_id uuid default null
)
returns table (
  total_unique_ips bigint,
  unique_providers text[],
  logins_last_7_days bigint,
  logins_last_24_hours bigint,
  most_common_ip text,
  suspicious_activity boolean
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid;
begin
  v_user_id := coalesce(p_user_id, auth.uid());

  if v_user_id is null then
    raise exception 'User must be authenticated';
  end if;

  return query
  with login_stats as (
    select
      count(distinct ip_address) as unique_ips,
      array_agg(distinct provider) as providers,
      count(*) filter (where login_timestamp >= now() - interval '7 days') as logins_7d,
      count(*) filter (where login_timestamp >= now() - interval '24 hours') as logins_24h,
      mode() within group (order by ip_address) as most_common_ip_val
    from public.login_logs
    where user_id = v_user_id
  ),
  anomalies as (
    select
      (
        select count(*) from public.login_logs
        where user_id = v_user_id
          and login_timestamp >= now() - interval '1 hour'
      ) > 5 as suspicious
  )
  select
    login_stats.unique_ips,
    login_stats.providers,
    login_stats.logins_7d,
    login_stats.logins_24h,
    login_stats.most_common_ip_val,
    anomalies.suspicious
  from login_stats, anomalies;
end;
$$;

-- 4. DYNAMIC RPC: Uses variables and conditional logic
create or replace function public.bulk_update_login_status(
  p_user_id uuid,
  p_ids bigint[],
  p_new_status text
)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_updated_count int;
begin
  if auth.uid() != p_user_id and auth.role() != 'service_role' then
    raise exception 'Unauthorized';
  end if;

  update public.login_logs
  set status = p_new_status
  where user_id = p_user_id and id = any(p_ids);

  get diagnostics v_updated_count = row_count;

  return json_build_object(
    'success', true,
    'updated_count', v_updated_count
  );
exception when others then
  return json_build_object(
    'success', false,
    'message', SQLERRM
  );
end;
$$;

-- 5. CACHING RPC: Results stored in materialized view concept
create or replace function public.get_login_report(p_days integer default 30)
returns table (
  provider text,
  total_logins bigint,
  unique_users bigint,
  success_rate numeric
)
language plpgsql
security definer
set search_path = public
as $$
begin
  return query
  select
    login_logs.provider,
    count(*)::bigint as total_logins,
    count(distinct login_logs.user_id)::bigint as unique_users,
    (
      count(*) filter (where login_logs.status = 'success')::numeric /
      count(*)::numeric * 100
    ) as success_rate
  from public.login_logs
  where login_logs.login_timestamp >= now() - (p_days || ' days')::interval
  group by login_logs.provider;
end;
$$;

-- 6. RECURSIVE RPC: Example with CTEs
create or replace function public.get_user_login_timeline(
  p_user_id uuid,
  p_start_date timestamp with time zone default null,
  p_end_date timestamp with time zone default null
)
returns table (
  date_bucket date,
  login_count bigint,
  providers text[],
  avg_logins_per_hour numeric
)
language plpgsql
security definer
set search_path = public
as $$
begin
  return query
  with date_range as (
    select 
      date_trunc('day', ll.login_timestamp)::date as bucket_date,
      count(*)::bigint as count,
      array_agg(distinct ll.provider) as provs,
      count(*)::numeric / 24 as per_hour
    from public.login_logs ll
    where ll.user_id = p_user_id
      and (p_start_date is null or ll.login_timestamp >= p_start_date)
      and (p_end_date is null or ll.login_timestamp <= p_end_date)
      and (auth.uid() = p_user_id or auth.role() = 'service_role')
    group by 1
  )
  select * from date_range order by bucket_date desc;
end;
$$;
