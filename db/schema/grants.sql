do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'inspector') then
        create role inspector login password 'NetoSQL2025';
    else
        alter role inspector with login password 'NetoSQL2025';
    end if;

    execute format('grant connect, temporary on database %I to inspector', current_database());
end
$$;

grant all privileges on schema mazgo_food to inspector;
grant all privileges on all tables in schema mazgo_food to inspector;
grant all privileges on all sequences in schema mazgo_food to inspector;
grant all privileges on all routines in schema mazgo_food to inspector;

alter default privileges in schema mazgo_food grant all privileges on tables to inspector;
alter default privileges in schema mazgo_food grant all privileges on sequences to inspector;
alter default privileges in schema mazgo_food grant all privileges on routines to inspector;
alter default privileges in schema mazgo_food grant usage on types to inspector;

grant usage on schema exts to inspector;
grant execute on all functions in schema exts to inspector;

grant usage on schema information_schema to inspector;
grant usage on schema pg_catalog to inspector;
