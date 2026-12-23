-- Creates the application user. An existing user, and its password, is left as it is.
SELECT format('CREATE ROLE %I WITH LOGIN INHERIT PASSWORD %L', :'db_user', :'db_password')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'db_user')
\gexec
