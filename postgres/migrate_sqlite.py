"""Copy the existing research SQLite schema and rows into local PostgreSQL.

This is intentionally a one-time, non-destructive import: it refuses to run when
the PostgreSQL research schema already exists. It leaves SQLite untouched.
"""

from __future__ import annotations

import argparse
import csv
import re
import sqlite3
import subprocess
import tempfile
from pathlib import Path


PSQL = Path("/opt/homebrew/opt/postgresql@17/bin/psql")
SCHEMA_SQL = Path(__file__).resolve().parents[1] / "schema" / "schema.sql"


def psql(database: str, sql_file: Path, *, host: str, port: int, user: str) -> None:
    subprocess.run(
        [str(PSQL), "-X", "-v", "ON_ERROR_STOP=1", "-h", host, "-p", str(port),
         "-U", user, "-d", database, "-f", str(sql_file)],
        check=True,
    )


def quote_identifier(name: str) -> str:
    return '"' + name.replace('"', '""') + '"'


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sqlite", type=Path, required=True)
    parser.add_argument("--database", default="grad_research")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=5432)
    parser.add_argument("--user", default="rahularvind")
    args = parser.parse_args()

    source = sqlite3.connect(f"file:{args.sqlite}?mode=ro", uri=True)
    source.row_factory = sqlite3.Row
    ddl = SCHEMA_SQL.read_text()
    ddl = re.sub(r"^PRAGMA[^;]*;\s*", "", ddl, flags=re.MULTILINE)
    ddl = re.sub(r"\bREAL\b", "DOUBLE PRECISION", ddl)
    # Defer foreign-key checks until all tables have been copied in one transaction.
    ddl = re.sub(
        r"(REFERENCES\s+\w+\s*\([^)]*\))",
        r"\1 DEFERRABLE INITIALLY DEFERRED",
        ddl,
        flags=re.IGNORECASE,
    )
    table_names = re.findall(r"CREATE TABLE\s+(\w+)\s*\(", ddl, re.IGNORECASE)
    assert table_names, "No tables found in schema.sql"

    with tempfile.TemporaryDirectory(prefix="research_pg_import_") as temp_dir:
        temp = Path(temp_dir)
        setup = temp / "setup.sql"
        setup.write_text("CREATE SCHEMA research;\nSET search_path TO research, public;\n" + ddl)
        psql(args.database, setup, host=args.host, port=args.port, user=args.user)

        load = temp / "load.sql"
        with load.open("w") as script:
            script.write("BEGIN;\nSET CONSTRAINTS ALL DEFERRED;\n")
            for table in table_names:
                cols = [row["name"] for row in source.execute(f"PRAGMA table_info({quote_identifier(table)})")]
                if not cols:
                    raise RuntimeError(f"Missing source SQLite table: {table}")
                csv_path = temp / f"{table}.csv"
                count = 0
                with csv_path.open("w", newline="") as out:
                    writer = csv.writer(out)
                    for row in source.execute(f"SELECT * FROM {quote_identifier(table)}"):
                        writer.writerow([r"\N" if value is None else value for value in row])
                        count += 1
                column_list = ", ".join(quote_identifier(c) for c in cols)
                script.write(
                    f"\\copy research.{quote_identifier(table)} ({column_list}) "
                    f"FROM '{csv_path}' WITH (FORMAT csv, NULL '\\N')\n"
                )
                print(f"Exported {table}: {count:,} rows", flush=True)
            script.write("COMMIT;\n")
        psql(args.database, load, host=args.host, port=args.port, user=args.user)
    source.close()
    print("Import complete. SQLite was not changed.")


if __name__ == "__main__":
    main()
