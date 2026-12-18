-- The image creates the bootstrap account with the supplied SCRAM secret.
-- Transfer its verifier to an unprivileged login, leaving postgres accessible
-- only via the local maintenance socket. No cleartext in SQL or server logs.
DO $$
DECLARE verifier text := (SELECT rolpassword FROM pg_authid WHERE rolname = 'postgres');
BEGIN
  IF verifier IS NULL OR verifier NOT LIKE 'SCRAM-SHA-256$%' THEN
    RAISE EXCEPTION 'expected a SCRAM verifier for the initial account';
  END IF;
  CREATE ROLE airim LOGIN;
  EXECUTE format('ALTER ROLE airim PASSWORD %L', verifier);
  ALTER ROLE postgres PASSWORD NULL;
END $$;
CREATE DATABASE database OWNER airim;
CREATE DATABASE message OWNER airim;
