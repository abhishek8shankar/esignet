# esignet-db-prereq

Runs the database steps that need a superuser, before eSignet 2.1.0 or later is installed: creating the database, the application user and its permissions. eSignet creates and upgrades its own tables.

The job is safe to run again. It does not drop anything, and it does not change the password of an existing user.

## Install
From `deploy/db-prereq`, after updating `values.yaml`:
```sh
./db-prereq-init.sh
```
Or directly, if both secrets (superuser and application user) are already in the namespace:
```sh
helm dependency update helm/esignet-db-prereq
helm -n esignet upgrade --install esignet-db-prereq helm/esignet-db-prereq --wait --wait-for-jobs
```

## Design
Goose does not cover superuser steps, so a small shell engine runs them with each DB system's own client.

* `scripts/db-prereq.sh` is the engine. It checks the input, waits for the server, runs the scripts in order, and then checks that the application user can log in and create a table. It contains nothing specific to a DB system.
* `scripts/<dbType>/driver.sh` connects the engine to a client tool.
* `scripts/<dbType>/NN_*.sql` are the scripts.

On PostgreSQL the application user becomes the owner of the `esignet` schema and everything in it. This is needed because only an owner can alter a table, and in databases created before 2.1.0 the superuser owns the tables.

## Switch the DB type
Set `dbType` to `postgresql` or `mysql`, and check the host and superuser secret under `databases.<dbType>`. With `db-prereq-init.sh`, also set `SU_SECRET_SOURCE=<namespace>/<secret>`.

This prepares the database only. The eSignet service itself must also support the DB system; up to 2.0.0 it supports PostgreSQL only.

## Add a DB system
No change to the engine or the templates is needed.

1. Create `scripts/<name>/`. Use lower case letters and digits only.
2. Add a `driver.sh` that defines:
   * `db_ping`: connects as the superuser
   * `db_run_script <file>`: runs a script as the superuser, and fails on the first error
   * `db_verify`: checks that the application user can log in and create a table

   The engine provides `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_SU_USER` and `DB_SU_PASSWORD`.
3. Add the scripts as `01_*.sql`, `02_*.sql` and so on. Each must be safe to run again.
4. Add `databases.<name>` to the values, with an image that contains bash and the client tool.

## Run without Kubernetes
```sh
DB_TYPE=postgresql DB_HOST=localhost DB_PORT=5432 DB_NAME=mosip_esignet DB_USER=esignetuser \
DB_PASSWORD=... DB_SU_USER=postgres DB_SU_PASSWORD=... scripts/db-prereq.sh
```
