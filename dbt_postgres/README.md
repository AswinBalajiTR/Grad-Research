# dbt on PostgreSQL

This dbt project reads the `research` source schema and builds four analysis
tables plus the `PolicyEventHistory` snapshot in the `dbt` schema. It is
independent of the FastAPI service. The model files, source definitions, data
tests, and snapshot definition are in this directory.

Copy `profiles.example.yml` to `profiles.yml` locally, then provide the RDS
host, dbt database user, and password through the environment variables shown
in that file. Do not commit `profiles.yml` with real credentials.

```sh
python3 -m venv .venv
./.venv/bin/pip install -r requirements.txt
./.venv/bin/dbt debug --profiles-dir .
./.venv/bin/dbt run --profiles-dir .
./.venv/bin/dbt test --profiles-dir .
./.venv/bin/dbt snapshot --profiles-dir .
```

The provided database backup already contains the initial materialized tables
and the existing 32-row policy-event snapshot baseline. A later `dbt run`
rebuilds the four analysis tables; a later `dbt snapshot` records new versions
only when tracked source fields have changed. Keep the restored `dbt` schema if
you need the snapshot history.
