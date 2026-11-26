# Grad Research

Research scripts are grouped under [`code/`](code/README.md), source data and generated results under [`data/`](data/README.md), and the dashboard under `demo/`.

From the repository root, install `requirements.txt` and run `streamlit run demo/app.py`.

## PostgreSQL, dbt, and API

The `database` branch includes the PostgreSQL and API setup. The actual
PostgreSQL table definitions are in
[`postgres/schema_postgres.sql`](postgres/schema_postgres.sql); the dbt models,
tests, and snapshot are in [`dbt_postgres/`](dbt_postgres/README.md); and the
API is in [`api/`](api/README.md). The database backup is transferred privately
and is not stored in Git.
