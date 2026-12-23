-- From 2.1.0 eSignet runs its own DDL, so the application user must own the schema and
-- everything in it. In databases created before 2.1.0 the superuser owns these objects.
\connect :"db_name"

GRANT CONNECT, TEMPORARY ON DATABASE :"db_name" TO :"db_user";

CREATE SCHEMA IF NOT EXISTS :"db_schema" AUTHORIZATION :"db_user";
ALTER SCHEMA :"db_schema" OWNER TO :"db_user";

-- Tables, partitioned tables, views, materialized views and standalone sequences.
-- Sequences that belong to a table column, and indexes, follow their table.
SELECT format('ALTER %s %I.%I OWNER TO %I',
              CASE c.relkind WHEN 'v' THEN 'VIEW' WHEN 'm' THEN 'MATERIALIZED VIEW'
                             WHEN 'S' THEN 'SEQUENCE' ELSE 'TABLE' END,
              n.nspname, c.relname, :'db_user')
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = :'db_schema'
  AND c.relkind IN ('r', 'p', 'v', 'm', 'S')
  AND pg_get_userbyid(c.relowner) <> :'db_user'
  AND NOT EXISTS (SELECT 1 FROM pg_depend d
                  WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid
                    AND d.deptype IN ('a', 'i') AND c.relkind = 'S')
ORDER BY c.relkind = 'S', c.relname
\gexec

-- Functions and procedures, except those that belong to an extension.
SELECT format('ALTER ROUTINE %s OWNER TO %I', p.oid::regprocedure, :'db_user')
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = :'db_schema'
  AND p.prokind IN ('f', 'p')
  AND pg_get_userbyid(p.proowner) <> :'db_user'
  AND NOT EXISTS (SELECT 1 FROM pg_depend d
                  WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.deptype = 'e')
\gexec
