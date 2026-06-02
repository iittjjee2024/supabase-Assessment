-- Task 1: RLS (Row Level Security) Examples
-- This file demonstrates various RLS policies and security patterns

-- 1. BASIC RLS: Users can only access their own data
-- The login_logs table already has this policy:
-- create policy "Users can view their own login logs"
--   on public.login_logs for select
--   using (auth.uid() = user_id);

-- 2. ADVANCED RLS: Hierarchical access control
create table if not exists public.team_members (
  id bigserial primary key,
  team_id bigint not null,
  user_id uuid not null references auth.users(id),
  role text not null default 'member', -- 'owner', 'admin', 'member'
  created_at timestamp with time zone default now()
);

create table if not exists public.team_data (
  id bigserial primary key,
  team_id bigint not null,
  data jsonb,
  created_by uuid not null references auth.users(id),
  created_at timestamp with time zone default now()
);

-- Enable RLS on team tables
alter table public.team_members enable row level security;
alter table public.team_data enable row level security;

-- RLS Policy: Users can view team data if they're a team member
create policy "Users can view team data if member"
  on public.team_data for select
  using (
    team_id in (
      select team_id from public.team_members where user_id = auth.uid()
    )
  );

-- RLS Policy: Only team admins/owners can update team data
create policy "Only team admins can update team data"
  on public.team_data for update
  using (
    team_id in (
      select team_id from public.team_members 
      where user_id = auth.uid() and role in ('admin', 'owner')
    )
  );

-- RLS Policy: Only team admins can add new data
create policy "Only team admins can insert team data"
  on public.team_data for insert
  with check (
    team_id in (
      select team_id from public.team_members 
      where user_id = auth.uid() and role in ('admin', 'owner')
    )
  );

-- 3. ADVANCED RLS: Audit logging with role-based access
create table if not exists public.audit_logs (
  id bigserial primary key,
  action text not null,
  user_id uuid not null,
  table_name text,
  record_id bigint,
  old_data jsonb,
  new_data jsonb,
  created_at timestamp with time zone default now()
);

alter table public.audit_logs enable row level security;

-- RLS Policy: Service role can insert audit logs
create policy "Service role can insert audit logs"
  on public.audit_logs for insert
  with check (true);

-- RLS Policy: Users can only see audit logs about their own actions
create policy "Users can view their own audit logs"
  on public.audit_logs for select
  using (user_id = auth.uid() or auth.role() = 'service_role');

-- 4. RECURSIVE RLS: Parent-child relationships
create table if not exists public.documents (
  id bigserial primary key,
  user_id uuid not null references auth.users(id),
  title text not null,
  created_at timestamp with time zone default now()
);

create table if not exists public.document_versions (
  id bigserial primary key,
  document_id bigint not null references public.documents(id) on delete cascade,
  version_number int not null,
  content text,
  created_at timestamp with time zone default now()
);

alter table public.documents enable row level security;
alter table public.document_versions enable row level security;

-- RLS Policy: Users can only access their own documents
create policy "Users can view their own documents"
  on public.documents for select
  using (user_id = auth.uid());

-- RLS Policy: Users can only access versions of their own documents
create policy "Users can view versions of their documents"
  on public.document_versions for select
  using (
    document_id in (
      select id from public.documents where user_id = auth.uid()
    )
  );

-- 5. RLS with LEAKPROOF functions for extra security
create function public.is_document_owner(doc_id bigint)
returns boolean
language sql
security definer
set search_path = public
leakproof
as $$
  select exists (
    select 1 from public.documents 
    where id = doc_id and user_id = auth.uid()
  );
$$;

-- Use the leakproof function in RLS policies for better performance
create policy "Users can delete their documents"
  on public.documents for delete
  using (is_document_owner(id));
