\getenv app_password HOTEL_APP_PASSWORD

SELECT format('CREATE ROLE hotel_app LOGIN PASSWORD %L', :'app_password')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hotel_app')
\gexec

GRANT CONNECT ON DATABASE hotel TO hotel_app;
GRANT USAGE ON SCHEMA public TO hotel_app;

\i /opt/hotel/app_privileges.sql
