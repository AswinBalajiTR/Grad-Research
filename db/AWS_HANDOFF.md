# AWS handoff: PostgreSQL, dbt, and FastAPI

The `database` branch starts from the latest `main` and retains the schema
diagram in `db/`. It adds the PostgreSQL schema, dbt project, and read-only
FastAPI service. The running PostgreSQL cluster and its backup are not Git
files.

## Files to receive separately

Rahul's local backup is
`/Users/rahularvind/Desktop/Project/handoff/grad_research_2026-11-24.dump`.
Transfer this 57 MB file through a private file share or private S3 bucket;
do not commit it to Git. Its SHA-256 checksum is:

```text
3feba81bc15c7bf308148b94f0588594d736d1afec0d95aba31f3c0129a21ae8  grad_research_2026-11-24.dump
```

The backup contains both the `research` source tables and the `dbt` tables,
including the initial `PolicyEventHistory` snapshot. It includes the H-1B
records already imported locally, even though the 127 MB H-1B source CSV is
intentionally excluded from Git. The existing `main` branch already contains
the committed collection code and other committed research data. The API needs
PostgreSQL, not the source CSV files, at runtime.

## 1. Create the AWS database

Create an **Amazon RDS for PostgreSQL 17** instance and name its initial
database `grad_research`. Prefer a private RDS instance in the VPC that will
also be used by App Runner. Record the endpoint, port, region, and master user.
RDS and App Runner incur AWS charges; review the account's cost estimate before
creating either service. Never put the database password in Git.

## 2. Restore the backup

Run the following from a machine that can reach RDS, such as an EC2 instance
in the same VPC. Use a PostgreSQL 17 client. Download the backup from the
private transfer location, verify its checksum with `shasum -a 256` or
`sha256sum`, then run:

```sh
PGSSLMODE=require pg_restore \
  --host=<rds-endpoint> --port=5432 --username=<rds-master-user> \
  --dbname=grad_research --no-owner --no-acl --exit-on-error \
  grad_research_2026-11-24.dump
```

Enter the RDS password at the prompt. Restore into an **empty** database; do
not run `postgres/schema_postgres.sql` first, because the archive creates the
schemas and tables. The SQL file is provided for review.

Verify in `psql` or pgAdmin:

```sql
SELECT count(*) FROM research.institution;             -- 6,013
SELECT count(*) FROM research.h1b_lca;                 -- 539,976
SELECT count(*) FROM research.indicator_observation;   -- 1,500,345
SELECT count(*) FROM dbt."PolicyEventHistory";         -- 32 at handoff
```

## 3. Give the API read-only database access

While connected to `grad_research` as the owner of the restored tables, create
a separate database login for the public API. In `psql`, `\password` prompts
for a secret without storing it in a source file:

```sql
CREATE ROLE api_reader LOGIN;
\password api_reader
GRANT CONNECT ON DATABASE grad_research TO api_reader;
GRANT USAGE ON SCHEMA research, dbt TO api_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA research, dbt TO api_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA dbt GRANT SELECT ON TABLES TO api_reader;
```

If dbt later runs under a different database owner, configure that owner's
default privileges too, or repeat the SELECT grant after new tables are made.

## 4. Deploy FastAPI with App Runner

In AWS App Runner, create a service from the GitHub `database` branch. Set the
source directory to `api` and choose the included `api/apprunner.yaml`
configuration. Configure outgoing traffic through a VPC connector in the RDS
VPC. Allow inbound PostgreSQL port 5432 on the RDS security group **from the
VPC connector's security group**.

Store a connection string for `api_reader` in AWS Secrets Manager and expose
it to the service as the `DATABASE_URL` environment variable. The connection
string has this form (URL-encode any special password characters):

```text
postgresql://api_reader:<password>@<rds-endpoint>:5432/grad_research?sslmode=require
```

Give the App Runner instance role permission to read that secret. The service
listens on port 8000. After deployment, open the App Runner HTTPS URL with
`/health` and `/docs` appended. `/docs` lets the professor try the read-only
endpoints; `/health` confirms that the API can reach RDS.

## 5. Point dbt at the same RDS database

On a machine that can reach the private RDS instance, install
`dbt_postgres/requirements.txt`. Copy `dbt_postgres/profiles.example.yml` to
`profiles.yml` and set its environment variables to the RDS host, database
user, and password. Run `dbt debug`, `dbt test`, and later `dbt run` or
`dbt snapshot` from that directory. The restored backup already contains the
first dbt tables and snapshot, so there is no need to run dbt before the API's
first read. Snapshot history lives in RDS; preserve the `dbt` schema.

## References

- [AWS: importing PostgreSQL into RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/PostgreSQL.Procedural.Importing.html)
- [AWS: App Runner access to a private VPC/RDS](https://docs.aws.amazon.com/apprunner/latest/dg/network-vpc.html)
- [AWS: App Runner secret environment variables](https://docs.aws.amazon.com/apprunner/latest/dg/env-variable-manage.html)
