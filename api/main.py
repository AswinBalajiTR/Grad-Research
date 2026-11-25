"""Read-only research API backed by the PostgreSQL dbt project."""

from __future__ import annotations

import os
from contextlib import closing

import psycopg2
from psycopg2.extras import RealDictCursor
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware


app = FastAPI(
    title="Grad Research API",
    description="Selected research data from PostgreSQL and dbt models.",
    version="1.0.0",
)

origins = [item.strip() for item in os.getenv("CORS_ORIGINS", "").split(",") if item.strip()]
if origins:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=origins,
        allow_methods=["GET"],
        allow_headers=["*"],
    )


def fetch(sql: str, params: tuple = ()) -> list[dict]:
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        raise HTTPException(status_code=503, detail="DATABASE_URL is not configured")
    try:
        with closing(psycopg2.connect(database_url, connect_timeout=5)) as connection:
            with connection.cursor(cursor_factory=RealDictCursor) as cursor:
                cursor.execute(sql, params)
                return [dict(row) for row in cursor.fetchall()]
    except psycopg2.Error:
        raise HTTPException(status_code=503, detail="Database unavailable") from None


@app.get("/")
def home() -> dict:
    return {"name": "Grad Research API", "documentation": "/docs"}


@app.get("/health")
def health() -> dict:
    fetch("SELECT 1 AS ok")
    return {"status": "ok"}


@app.get("/institutions")
def institutions(
    search: str = Query(default="", max_length=100),
    limit: int = Query(default=20, ge=1, le=100),
) -> list[dict]:
    """Find university names and their database IDs."""
    return fetch(
        """SELECT institution_id, name, sector, ipeds_unitid
           FROM research.institution
           WHERE name ILIKE %s
           ORDER BY name, institution_id
           LIMIT %s""",
        (f"%{search}%", limit),
    )


@app.get("/enrollment")
def enrollment(
    institution_id: int | None = Query(default=None, ge=1),
    limit: int = Query(default=20, ge=1, le=100),
) -> list[dict]:
    """Enrollment observations joined to university names and periods."""
    where = "WHERE e.institution_id = %s" if institution_id is not None else ""
    params = (institution_id, limit) if institution_id is not None else (limit,)
    return fetch(
        f"""SELECT e.observation_id, i.institution_id, i.name AS university,
                   p.label AS period, e.academic_level, e.country_scope,
                   e.measure, e.student_count
            FROM research.institution_enrollment AS e
            JOIN research.institution AS i USING (institution_id)
            JOIN research.time_period AS p USING (period_id)
            {where}
            ORDER BY i.name, p.start_date, e.observation_id
            LIMIT %s""",
        params,
    )


@app.get("/policy-discussion")
def policy_discussion(limit: int = Query(default=10, ge=1, le=100)) -> list[dict]:
    """Policy events and reviewed comment counts, built by dbt."""
    return fetch(
        """SELECT event_id, title, event_date, labeled_comments,
                  positive_comments, negative_comments, neutral_comments
           FROM dbt."PolicyEventDiscussion"
           ORDER BY labeled_comments DESC, event_id
           LIMIT %s""",
        (limit,),
    )


@app.get("/h1b/monthly")
def h1b_monthly(
    state: str = Query(default="NY", pattern="^[A-Za-z]{2}$"),
    limit: int = Query(default=12, ge=1, le=100),
) -> list[dict]:
    """Monthly labor condition application counts by worksite state."""
    return fetch(
        """SELECT decision_month, worksite_state, case_status, lca_cases
           FROM dbt."H1BFilingByMonthState"
           WHERE worksite_state = %s
           ORDER BY decision_month DESC, case_status
           LIMIT %s""",
        (state.upper(), limit),
    )


@app.get("/snapshot-status")
def snapshot_status() -> dict:
    """Current and historical versions in the policy-event snapshot."""
    return fetch(
        """SELECT count(*) AS stored_versions,
                  count(*) FILTER (WHERE dbt_valid_to IS NULL) AS current_versions
           FROM dbt."PolicyEventHistory"
        """
    )[0]
