-- Every table in `public` must have row level security enabled (PRD 4.3).
begin;
create extension if not exists pgtap with schema extensions;

select plan(3);

create view pg_temp.tables_without_rls as
  select c.relname::text as table_name
  from pg_class c
  where c.relnamespace = 'public'::regnamespace
    and c.relkind in ('r', 'p')
    and not c.relrowsecurity;

select is_empty(
  'select table_name from pg_temp.tables_without_rls',
  'every public table has RLS enabled'
);

-- Prove the guard can fail. The rollback removes both tables.
create table public.rls_guard_unprotected (id int);
create table public.rls_guard_protected (id int);
alter table public.rls_guard_protected enable row level security;

select isnt_empty(
  $$select 1 from pg_temp.tables_without_rls
    where table_name = 'rls_guard_unprotected'$$,
  'the guard reports a table without RLS'
);

select is_empty(
  $$select 1 from pg_temp.tables_without_rls
    where table_name = 'rls_guard_protected'$$,
  'the guard accepts a table with RLS'
);

select * from finish();
rollback;
