-- Proposed SQLite research schema, based on official GitHub main at 4bea124.
-- Definitions only: no repository data is loaded by this file.
PRAGMA foreign_keys = ON;

CREATE TABLE source_dataset (
    source_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    publisher TEXT NOT NULL,
    source_url TEXT,
    release_or_accessed_at TEXT,
    definition_note TEXT,
    UNIQUE (name, release_or_accessed_at)
);

CREATE TABLE time_period (
    period_id INTEGER PRIMARY KEY,
    label TEXT NOT NULL,
    grain TEXT NOT NULL CHECK (grain IN ('day','month','quarter','fall','fiscal_year','year')),
    start_date TEXT NOT NULL,
    end_date TEXT NOT NULL,
    CHECK (end_date >= start_date),
    UNIQUE (label, grain)
);

CREATE TABLE geo_unit (
    geo_id INTEGER PRIMARY KEY,
    geo_type TEXT NOT NULL CHECK (geo_type IN
        ('national','state','county','metro','zcta','region','nationality',
         'residence_country','citizenship_country','summary')),
    geo_code TEXT NOT NULL,
    geo_name TEXT NOT NULL,
    parent_geo_id INTEGER REFERENCES geo_unit(geo_id),
    UNIQUE (geo_type, geo_code)
);

CREATE TABLE institution (
    institution_id INTEGER PRIMARY KEY,
    ipeds_unitid TEXT UNIQUE,
    name TEXT NOT NULL,
    sector TEXT,
    state_geo_id INTEGER REFERENCES geo_unit(geo_id),
    county_geo_id INTEGER REFERENCES geo_unit(geo_id),
    zip5 TEXT,
    latitude REAL,
    longitude REAL
);

CREATE TABLE institution_zip (
    institution_id INTEGER NOT NULL REFERENCES institution(institution_id),
    zcta_geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    distance_miles REAL NOT NULL CHECK (distance_miles >= 0),
    PRIMARY KEY (institution_id, zcta_geo_id)
);

CREATE TABLE policy_event (
    event_id TEXT PRIMARY KEY,
    source_record_id TEXT UNIQUE,
    title TEXT NOT NULL,
    topic TEXT,
    document_type TEXT,
    event_date TEXT NOT NULL,
    earliest_signal_date TEXT,
    effective_date TEXT,
    end_date_inclusive TEXT,
    india_relevance TEXT,
    source_verified INTEGER NOT NULL DEFAULT 0 CHECK (source_verified IN (0,1)),
    source_id INTEGER REFERENCES source_dataset(source_id),
    notes TEXT
);

CREATE TABLE policy_event_window (
    event_id TEXT NOT NULL REFERENCES policy_event(event_id),
    window_name TEXT NOT NULL CHECK (window_name IN
        ('baseline','anticipation','immediate','extended','other')),
    start_date TEXT NOT NULL,
    end_date TEXT NOT NULL,
    CHECK (end_date >= start_date),
    PRIMARY KEY (event_id, window_name)
);

CREATE TABLE reddit_post (
    post_id TEXT PRIMARY KEY,
    subreddit TEXT NOT NULL,
    posted_utc TEXT,
    title TEXT,
    body TEXT,
    post_url TEXT,
    score INTEGER,
    source_id INTEGER REFERENCES source_dataset(source_id)
);

CREATE TABLE event_post (
    event_id TEXT NOT NULL REFERENCES policy_event(event_id),
    post_id TEXT NOT NULL REFERENCES reddit_post(post_id),
    review_decision TEXT NOT NULL CHECK (review_decision IN ('include','exclude','pending')),
    review_note TEXT,
    comments_complete INTEGER CHECK (comments_complete IN (0,1)),
    PRIMARY KEY (event_id, post_id)
);

CREATE TABLE reddit_comment (
    comment_id TEXT PRIMARY KEY,
    post_id TEXT NOT NULL REFERENCES reddit_post(post_id),
    parent_comment_id TEXT REFERENCES reddit_comment(comment_id),
    posted_utc TEXT NOT NULL,
    body TEXT,
    comment_url TEXT,
    score INTEGER,
    source_id INTEGER REFERENCES source_dataset(source_id),
    UNIQUE (post_id, comment_id)
);

CREATE TABLE event_comment_label (
    event_id TEXT NOT NULL,
    post_id TEXT NOT NULL,
    comment_id TEXT NOT NULL,
    sentiment TEXT CHECK (sentiment IN
        ('positive','negative','neutral','unclassifiable')),
    model_sentiment TEXT CHECK (model_sentiment IN
        ('positive','negative','neutral','unclassifiable')),
    label_source TEXT,
    model_name TEXT,
    review_note TEXT,
    PRIMARY KEY (event_id, comment_id),
    FOREIGN KEY (event_id, post_id) REFERENCES event_post(event_id, post_id),
    FOREIGN KEY (post_id, comment_id) REFERENCES reddit_comment(post_id, comment_id)
);

CREATE TABLE theme (
    theme_id INTEGER PRIMARY KEY,
    theme_name TEXT NOT NULL UNIQUE,
    definition TEXT NOT NULL
);

CREATE TABLE comment_theme (
    event_id TEXT NOT NULL,
    comment_id TEXT NOT NULL,
    theme_id INTEGER NOT NULL REFERENCES theme(theme_id),
    coding_method TEXT NOT NULL,
    PRIMARY KEY (event_id, comment_id, theme_id),
    FOREIGN KEY (event_id, comment_id)
        REFERENCES event_comment_label(event_id, comment_id)
);

CREATE TABLE h1b_lca (
    case_number TEXT PRIMARY KEY,
    fiscal_year INTEGER NOT NULL,
    decision_date TEXT,
    case_status TEXT,
    employer_name TEXT,
    employer_city TEXT,
    employer_state TEXT,
    employer_zip TEXT,
    worksite_city TEXT,
    worksite_state TEXT,
    job_title TEXT,
    soc_code TEXT,
    soc_title TEXT,
    naics_code TEXT,
    wage_from REAL CHECK (wage_from IS NULL OR wage_from >= 0),
    wage_to REAL CHECK (wage_to IS NULL OR wage_to >= 0),
    wage_unit TEXT,
    full_time_position TEXT,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id)
);

CREATE TABLE h1b_employer_summary (
    summary_id INTEGER PRIMARY KEY,
    fiscal_year INTEGER NOT NULL,
    employer_name TEXT NOT NULL,
    employer_state TEXT,
    employer_city TEXT,
    employer_zip TEXT,
    naics_code TEXT,
    initial_approvals INTEGER CHECK (initial_approvals >= 0),
    initial_denials INTEGER CHECK (initial_denials >= 0),
    continuing_approvals INTEGER CHECK (continuing_approvals >= 0),
    continuing_denials INTEGER CHECK (continuing_denials >= 0),
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id)
);

CREATE TABLE institution_enrollment (
    observation_id INTEGER PRIMARY KEY,
    institution_id INTEGER NOT NULL REFERENCES institution(institution_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    academic_level TEXT NOT NULL,
    country_scope TEXT NOT NULL,
    measure TEXT NOT NULL,
    student_count INTEGER NOT NULL CHECK (student_count >= 0),
    source_definition TEXT NOT NULL,
    quality_flag TEXT,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    UNIQUE (institution_id, period_id, academic_level, country_scope, measure, source_id)
);

CREATE TABLE institution_intake (
    observation_id INTEGER PRIMARY KEY,
    institution_id INTEGER NOT NULL REFERENCES institution(institution_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    source_record_id TEXT,
    cohort TEXT NOT NULL,
    academic_level TEXT NOT NULL,
    country_scope TEXT NOT NULL,
    metric TEXT NOT NULL,
    student_count INTEGER NOT NULL CHECK (student_count >= 0),
    definition_note TEXT,
    quality_flag TEXT,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    UNIQUE (institution_id, period_id, cohort, academic_level, country_scope, metric, source_id)
);

CREATE TABLE indicator_measure (
    measure_id INTEGER PRIMARY KEY,
    measure_code TEXT NOT NULL UNIQUE,
    display_name TEXT NOT NULL,
    unit TEXT NOT NULL,
    definition TEXT NOT NULL,
    frequency TEXT NOT NULL CHECK (frequency IN ('month','quarter','fall','year'))
);

CREATE TABLE indicator_observation (
    observation_id INTEGER PRIMARY KEY,
    geo_id INTEGER REFERENCES geo_unit(geo_id),
    institution_id INTEGER REFERENCES institution(institution_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    measure_id INTEGER NOT NULL REFERENCES indicator_measure(measure_id),
    value REAL NOT NULL,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    quality_flag TEXT,
    CHECK ((geo_id IS NOT NULL AND institution_id IS NULL) OR
           (geo_id IS NULL AND institution_id IS NOT NULL))
);

-- Source-specific tables for the boxes in the teammate's ER diagram. The
-- indicator_observation table above retains the original long-format records
-- for audit; the tables below are typed reporting tables populated from them.
CREATE TABLE sevis_students (
    geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    measure_code TEXT NOT NULL,
    students INTEGER NOT NULL CHECK (students >= 0),
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (geo_id, period_id, measure_code, source_id)
);

CREATE TABLE visa_issuance (
    nationality_geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    visa_class TEXT NOT NULL,
    issued INTEGER NOT NULL CHECK (issued >= 0),
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (nationality_geo_id, period_id, visa_class, source_id)
);

CREATE TABLE i94_arrival (
    residence_geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    visa_group TEXT NOT NULL,
    arrivals INTEGER NOT NULL CHECK (arrivals >= 0),
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (residence_geo_id, period_id, visa_group, source_id)
);

CREATE TABLE employment (
    geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    series_code TEXT NOT NULL,
    jobs_thousands REAL NOT NULL CHECK (jobs_thousands >= 0),
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (geo_id, period_id, series_code, source_id)
);

CREATE TABLE college_labor (
    geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    industry TEXT NOT NULL CHECK (industry IN ('colleges','all_industries')),
    ownership TEXT NOT NULL,
    employment_jobs REAL,
    total_wages_usd REAL,
    avg_weekly_wage_usd REAL,
    establishments INTEGER,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (geo_id, period_id, industry, ownership, source_id)
);

CREATE TABLE rent_index (
    zcta_geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    rent_usd REAL NOT NULL CHECK (rent_usd >= 0),
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (zcta_geo_id, period_id, source_id)
);

CREATE TABLE population (
    county_geo_id INTEGER NOT NULL REFERENCES geo_unit(geo_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    population_count INTEGER CHECK (population_count >= 0),
    international_migration_count INTEGER,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (county_geo_id, period_id, source_id)
);

CREATE TABLE student_exposure (
    geo_id INTEGER REFERENCES geo_unit(geo_id),
    institution_id INTEGER REFERENCES institution(institution_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    measure_code TEXT NOT NULL,
    value REAL NOT NULL,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    CHECK ((geo_id IS NOT NULL AND institution_id IS NULL) OR
           (geo_id IS NULL AND institution_id IS NOT NULL))
);

CREATE UNIQUE INDEX student_exposure_geo_key ON student_exposure
    (geo_id, period_id, measure_code, source_id) WHERE geo_id IS NOT NULL;
CREATE UNIQUE INDEX student_exposure_institution_key ON student_exposure
    (institution_id, period_id, measure_code, source_id) WHERE institution_id IS NOT NULL;

CREATE TABLE research_funding (
    institution_id INTEGER NOT NULL REFERENCES institution(institution_id),
    period_id INTEGER NOT NULL REFERENCES time_period(period_id),
    agency_group TEXT NOT NULL,
    grants_usd REAL NOT NULL,
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    PRIMARY KEY (institution_id, period_id, agency_group, source_id)
);

CREATE TABLE university_report (
    report_id INTEGER PRIMARY KEY,
    institution_id INTEGER NOT NULL REFERENCES institution(institution_id),
    source_id INTEGER NOT NULL REFERENCES source_dataset(source_id),
    report_kind TEXT NOT NULL CHECK (report_kind IN ('enrollment','intake')),
    UNIQUE (institution_id, source_id, report_kind)
);

CREATE UNIQUE INDEX indicator_geo_key ON indicator_observation
    (geo_id, period_id, measure_id, source_id) WHERE geo_id IS NOT NULL;
CREATE UNIQUE INDEX indicator_institution_key ON indicator_observation
    (institution_id, period_id, measure_id, source_id) WHERE institution_id IS NOT NULL;
CREATE INDEX indicator_geo_lookup ON indicator_observation (measure_id, geo_id, period_id);
CREATE INDEX indicator_institution_lookup ON indicator_observation (measure_id, institution_id, period_id);
CREATE INDEX h1b_decision_date ON h1b_lca (decision_date);
CREATE INDEX reddit_comment_post_date ON reddit_comment (post_id, posted_utc);
