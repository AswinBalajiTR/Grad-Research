# PostgreSQL database artifacts

`schema_postgres.sql` is the schema-only export from the local `grad_research`
PostgreSQL database. It includes 29 `research` source tables and the five dbt
tables (four models plus `PolicyEventHistory`). It contains no rows. For AWS,
restore the separately transferred compressed backup instead of running this
file first; the backup contains both the schema and data.

`migrate_sqlite.py` documents the one-time import from the local SQLite source
to PostgreSQL. Its Homebrew client path and default local connection are Mac
specific; it is not an AWS deployment script.

See [`../db/AWS_HANDOFF.md`](../db/AWS_HANDOFF.md) for the AWS sequence.
