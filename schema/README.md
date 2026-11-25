# Schema source and imports

`schema.sql` is the original SQLite definition used by
`load_official_main.py` for the committed files on `main`. It is kept as the
source of the relational design, not as an AWS restore script. The importer
uses the committed repository files and does not include the separately loaded
H-1B records.

`../postgres/schema_postgres.sql` is an export of the actual PostgreSQL table
definitions, including the dbt tables and snapshot. For AWS, restore the
separately transferred `pg_dump` archive into an empty PostgreSQL database;
the archive contains both definitions and rows. See `../db/AWS_HANDOFF.md`.
