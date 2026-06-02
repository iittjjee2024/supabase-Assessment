-- Create login_logs table for tracking user logins
create table if not exists public.login_logs (
  id bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  email text not null,
  provider text not null,
  login_timestamp timestamp with time zone default now(),
  ip_address text,
  user_agent text,
  status text default 'success',
  created_at timestamp with time zone default now()
);

-- Create user_profiles table for additional user info
create table if not exists public.user_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  avatar_url text,
  last_login timestamp with time zone,
  login_count integer default 0,
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now()
);

-- Enable RLS on login_logs
alter table public.login_logs enable row level security;
alter table public.user_profiles enable row level security;

-- RLS Policy: Users can only see their own login logs
create policy "Users can view their own login logs"
  on public.login_logs for select
  using (auth.uid() = user_id);

-- RLS Policy: Service role can insert login logs (for Edge Functions)
create policy "Service role can insert login logs"
  on public.login_logs for insert
  with check (true);

-- RLS Policy: Users can view their own profile
create policy "Users can view their own profile"
  on public.user_profiles for select
  using (auth.uid() = id);

-- RLS Policy: Users can update their own profile
create policy "Users can update their own profile"
  on public.user_profiles for update
  using (auth.uid() = id);

-- RLS Policy: Service role can insert profiles
create policy "Service role can insert profiles"
  on public.user_profiles for insert
  with check (true);

-- Create indexes for performance
create index if not exists login_logs_user_id_idx on public.login_logs(user_id);
create index if not exists login_logs_timestamp_idx on public.login_logs(login_timestamp);
create index if not exists login_logs_provider_idx on public.login_logs(provider);
