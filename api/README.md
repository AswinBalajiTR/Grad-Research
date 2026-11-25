# Research FastAPI service

This read-only API queries the restored PostgreSQL database. It uses source
tables in `research` and dbt reporting tables in `dbt`. `/docs` is FastAPI's
interactive API page.

For local development, install `requirements.txt` in a virtual environment,
set `DATABASE_URL` to a PostgreSQL connection URL, and run:

```sh
uvicorn main:app --host 127.0.0.1 --port 8000
```

Open <http://127.0.0.1:8000/docs>. Useful endpoints include `/health`,
`/institutions`, `/enrollment`, `/policy-discussion`, `/h1b/monthly`, and
`/snapshot-status`. Requests are read-only and list responses are capped at
100 rows. API requests do not run dbt or refresh source data.

For AWS App Runner, select the `database` branch and `api` source directory,
then use `apprunner.yaml`. Set `DATABASE_URL` through AWS Secrets Manager and
allow the App Runner VPC connector to reach the private RDS instance. See
[`../db/AWS_HANDOFF.md`](../db/AWS_HANDOFF.md) for the full sequence.
