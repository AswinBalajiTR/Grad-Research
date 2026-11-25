--
-- PostgreSQL database dump
--

\restrict ghwenZjGEbaU1VgTzG0UZfMcfhYDBpbzc6nsyuWINpV4eGiRxh3LZ5hgkDYd91O

-- Dumped from database version 17.12 (Homebrew)
-- Dumped by pg_dump version 17.12 (Homebrew)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: dbt; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA dbt;


--
-- Name: research; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA research;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: EconomicIndicatorObservation; Type: TABLE; Schema: dbt; Owner: -
--

CREATE TABLE dbt."EconomicIndicatorObservation" (
    observation_id integer,
    measure_code text,
    measure_name text,
    unit text,
    frequency text,
    period text,
    period_grain text,
    geo_type text,
    geo_code text,
    geo_name text,
    ipeds_unitid text,
    institution_name text,
    value double precision,
    quality_flag text,
    source_url text
);


--
-- Name: H1BFilingByMonthState; Type: TABLE; Schema: dbt; Owner: -
--

CREATE TABLE dbt."H1BFilingByMonthState" (
    decision_month text,
    worksite_state text,
    case_status text,
    lca_cases bigint
);


--
-- Name: InstitutionEnrollmentDetail; Type: TABLE; Schema: dbt; Owner: -
--

CREATE TABLE dbt."InstitutionEnrollmentDetail" (
    observation_id integer,
    institution_id integer,
    ipeds_unitid text,
    institution_name text,
    period text,
    period_grain text,
    academic_level text,
    country_scope text,
    measure text,
    student_count integer,
    source_definition text,
    quality_flag text,
    source_url text
);


--
-- Name: PolicyEventDiscussion; Type: TABLE; Schema: dbt; Owner: -
--

CREATE TABLE dbt."PolicyEventDiscussion" (
    event_id text,
    title text,
    topic text,
    event_date text,
    source_verified integer,
    source_url text,
    labeled_comments bigint,
    positive_comments bigint,
    negative_comments bigint,
    neutral_comments bigint,
    unclassifiable_comments bigint
);


--
-- Name: PolicyEventHistory; Type: TABLE; Schema: dbt; Owner: -
--

CREATE TABLE dbt."PolicyEventHistory" (
    event_id text,
    source_record_id text,
    title text,
    topic text,
    document_type text,
    event_date text,
    earliest_signal_date text,
    effective_date text,
    end_date_inclusive text,
    india_relevance text,
    source_verified integer,
    source_id integer,
    notes text,
    dbt_scd_id text,
    dbt_updated_at timestamp without time zone,
    dbt_valid_from timestamp without time zone,
    dbt_valid_to timestamp without time zone
);


--
-- Name: college_labor; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.college_labor (
    geo_id integer NOT NULL,
    period_id integer NOT NULL,
    industry text NOT NULL,
    ownership text NOT NULL,
    employment_jobs double precision,
    total_wages_usd double precision,
    avg_weekly_wage_usd double precision,
    establishments integer,
    source_id integer NOT NULL,
    CONSTRAINT college_labor_industry_check CHECK ((industry = ANY (ARRAY['colleges'::text, 'all_industries'::text])))
);


--
-- Name: comment_theme; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.comment_theme (
    event_id text NOT NULL,
    comment_id text NOT NULL,
    theme_id integer NOT NULL,
    coding_method text NOT NULL
);


--
-- Name: employment; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.employment (
    geo_id integer NOT NULL,
    period_id integer NOT NULL,
    series_code text NOT NULL,
    jobs_thousands double precision NOT NULL,
    source_id integer NOT NULL,
    CONSTRAINT employment_jobs_thousands_check CHECK ((jobs_thousands >= (0)::double precision))
);


--
-- Name: event_comment_label; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.event_comment_label (
    event_id text NOT NULL,
    post_id text NOT NULL,
    comment_id text NOT NULL,
    sentiment text,
    model_sentiment text,
    label_source text,
    model_name text,
    review_note text,
    CONSTRAINT event_comment_label_model_sentiment_check CHECK ((model_sentiment = ANY (ARRAY['positive'::text, 'negative'::text, 'neutral'::text, 'unclassifiable'::text]))),
    CONSTRAINT event_comment_label_sentiment_check CHECK ((sentiment = ANY (ARRAY['positive'::text, 'negative'::text, 'neutral'::text, 'unclassifiable'::text])))
);


--
-- Name: event_post; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.event_post (
    event_id text NOT NULL,
    post_id text NOT NULL,
    review_decision text NOT NULL,
    review_note text,
    comments_complete integer,
    CONSTRAINT event_post_comments_complete_check CHECK ((comments_complete = ANY (ARRAY[0, 1]))),
    CONSTRAINT event_post_review_decision_check CHECK ((review_decision = ANY (ARRAY['include'::text, 'exclude'::text, 'pending'::text])))
);


--
-- Name: geo_unit; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.geo_unit (
    geo_id integer NOT NULL,
    geo_type text NOT NULL,
    geo_code text NOT NULL,
    geo_name text NOT NULL,
    parent_geo_id integer,
    CONSTRAINT geo_unit_geo_type_check CHECK ((geo_type = ANY (ARRAY['national'::text, 'state'::text, 'county'::text, 'metro'::text, 'zcta'::text, 'region'::text, 'nationality'::text, 'residence_country'::text, 'citizenship_country'::text, 'summary'::text])))
);


--
-- Name: h1b_employer_summary; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.h1b_employer_summary (
    summary_id integer NOT NULL,
    fiscal_year integer NOT NULL,
    employer_name text NOT NULL,
    employer_state text,
    employer_city text,
    employer_zip text,
    naics_code text,
    initial_approvals integer,
    initial_denials integer,
    continuing_approvals integer,
    continuing_denials integer,
    source_id integer NOT NULL,
    CONSTRAINT h1b_employer_summary_continuing_approvals_check CHECK ((continuing_approvals >= 0)),
    CONSTRAINT h1b_employer_summary_continuing_denials_check CHECK ((continuing_denials >= 0)),
    CONSTRAINT h1b_employer_summary_initial_approvals_check CHECK ((initial_approvals >= 0)),
    CONSTRAINT h1b_employer_summary_initial_denials_check CHECK ((initial_denials >= 0))
);


--
-- Name: h1b_lca; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.h1b_lca (
    case_number text NOT NULL,
    fiscal_year integer NOT NULL,
    decision_date text,
    case_status text,
    employer_name text,
    employer_city text,
    employer_state text,
    employer_zip text,
    worksite_city text,
    worksite_state text,
    job_title text,
    soc_code text,
    soc_title text,
    naics_code text,
    wage_from double precision,
    wage_to double precision,
    wage_unit text,
    full_time_position text,
    source_id integer NOT NULL,
    CONSTRAINT h1b_lca_wage_from_check CHECK (((wage_from IS NULL) OR (wage_from >= (0)::double precision))),
    CONSTRAINT h1b_lca_wage_to_check CHECK (((wage_to IS NULL) OR (wage_to >= (0)::double precision)))
);


--
-- Name: i94_arrival; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.i94_arrival (
    residence_geo_id integer NOT NULL,
    period_id integer NOT NULL,
    visa_group text NOT NULL,
    arrivals integer NOT NULL,
    source_id integer NOT NULL,
    CONSTRAINT i94_arrival_arrivals_check CHECK ((arrivals >= 0))
);


--
-- Name: indicator_measure; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.indicator_measure (
    measure_id integer NOT NULL,
    measure_code text NOT NULL,
    display_name text NOT NULL,
    unit text NOT NULL,
    definition text NOT NULL,
    frequency text NOT NULL,
    CONSTRAINT indicator_measure_frequency_check CHECK ((frequency = ANY (ARRAY['month'::text, 'quarter'::text, 'fall'::text, 'year'::text])))
);


--
-- Name: indicator_observation; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.indicator_observation (
    observation_id integer NOT NULL,
    geo_id integer,
    institution_id integer,
    period_id integer NOT NULL,
    measure_id integer NOT NULL,
    value double precision NOT NULL,
    source_id integer NOT NULL,
    quality_flag text,
    CONSTRAINT indicator_observation_check CHECK ((((geo_id IS NOT NULL) AND (institution_id IS NULL)) OR ((geo_id IS NULL) AND (institution_id IS NOT NULL))))
);


--
-- Name: institution; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.institution (
    institution_id integer NOT NULL,
    ipeds_unitid text,
    name text NOT NULL,
    sector text,
    state_geo_id integer,
    county_geo_id integer,
    zip5 text,
    latitude double precision,
    longitude double precision
);


--
-- Name: institution_enrollment; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.institution_enrollment (
    observation_id integer NOT NULL,
    institution_id integer NOT NULL,
    period_id integer NOT NULL,
    academic_level text NOT NULL,
    country_scope text NOT NULL,
    measure text NOT NULL,
    student_count integer NOT NULL,
    source_definition text NOT NULL,
    quality_flag text,
    source_id integer NOT NULL,
    CONSTRAINT institution_enrollment_student_count_check CHECK ((student_count >= 0))
);


--
-- Name: institution_intake; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.institution_intake (
    observation_id integer NOT NULL,
    institution_id integer NOT NULL,
    period_id integer NOT NULL,
    source_record_id text,
    cohort text NOT NULL,
    academic_level text NOT NULL,
    country_scope text NOT NULL,
    metric text NOT NULL,
    student_count integer NOT NULL,
    definition_note text,
    quality_flag text,
    source_id integer NOT NULL,
    CONSTRAINT institution_intake_student_count_check CHECK ((student_count >= 0))
);


--
-- Name: institution_zip; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.institution_zip (
    institution_id integer NOT NULL,
    zcta_geo_id integer NOT NULL,
    distance_miles double precision NOT NULL,
    CONSTRAINT institution_zip_distance_miles_check CHECK ((distance_miles >= (0)::double precision))
);


--
-- Name: policy_event; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.policy_event (
    event_id text NOT NULL,
    source_record_id text,
    title text NOT NULL,
    topic text,
    document_type text,
    event_date text NOT NULL,
    earliest_signal_date text,
    effective_date text,
    end_date_inclusive text,
    india_relevance text,
    source_verified integer DEFAULT 0 NOT NULL,
    source_id integer,
    notes text,
    CONSTRAINT policy_event_source_verified_check CHECK ((source_verified = ANY (ARRAY[0, 1])))
);


--
-- Name: policy_event_window; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.policy_event_window (
    event_id text NOT NULL,
    window_name text NOT NULL,
    start_date text NOT NULL,
    end_date text NOT NULL,
    CONSTRAINT policy_event_window_check CHECK ((end_date >= start_date)),
    CONSTRAINT policy_event_window_window_name_check CHECK ((window_name = ANY (ARRAY['baseline'::text, 'anticipation'::text, 'immediate'::text, 'extended'::text, 'other'::text])))
);


--
-- Name: population; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.population (
    county_geo_id integer NOT NULL,
    period_id integer NOT NULL,
    population_count integer,
    international_migration_count integer,
    source_id integer NOT NULL,
    CONSTRAINT population_population_count_check CHECK ((population_count >= 0))
);


--
-- Name: reddit_comment; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.reddit_comment (
    comment_id text NOT NULL,
    post_id text NOT NULL,
    parent_comment_id text,
    posted_utc text NOT NULL,
    body text,
    comment_url text,
    score integer,
    source_id integer
);


--
-- Name: reddit_post; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.reddit_post (
    post_id text NOT NULL,
    subreddit text NOT NULL,
    posted_utc text,
    title text,
    body text,
    post_url text,
    score integer,
    source_id integer
);


--
-- Name: rent_index; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.rent_index (
    zcta_geo_id integer NOT NULL,
    period_id integer NOT NULL,
    rent_usd double precision NOT NULL,
    source_id integer NOT NULL,
    CONSTRAINT rent_index_rent_usd_check CHECK ((rent_usd >= (0)::double precision))
);


--
-- Name: research_funding; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.research_funding (
    institution_id integer NOT NULL,
    period_id integer NOT NULL,
    agency_group text NOT NULL,
    grants_usd double precision NOT NULL,
    source_id integer NOT NULL
);


--
-- Name: sevis_students; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.sevis_students (
    geo_id integer NOT NULL,
    period_id integer NOT NULL,
    measure_code text NOT NULL,
    students integer NOT NULL,
    source_id integer NOT NULL,
    CONSTRAINT sevis_students_students_check CHECK ((students >= 0))
);


--
-- Name: source_dataset; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.source_dataset (
    source_id integer NOT NULL,
    name text NOT NULL,
    publisher text NOT NULL,
    source_url text,
    release_or_accessed_at text,
    definition_note text
);


--
-- Name: student_exposure; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.student_exposure (
    geo_id integer,
    institution_id integer,
    period_id integer NOT NULL,
    measure_code text NOT NULL,
    value double precision NOT NULL,
    source_id integer NOT NULL,
    CONSTRAINT student_exposure_check CHECK ((((geo_id IS NOT NULL) AND (institution_id IS NULL)) OR ((geo_id IS NULL) AND (institution_id IS NOT NULL))))
);


--
-- Name: theme; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.theme (
    theme_id integer NOT NULL,
    theme_name text NOT NULL,
    definition text NOT NULL
);


--
-- Name: time_period; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.time_period (
    period_id integer NOT NULL,
    label text NOT NULL,
    grain text NOT NULL,
    start_date text NOT NULL,
    end_date text NOT NULL,
    CONSTRAINT time_period_check CHECK ((end_date >= start_date)),
    CONSTRAINT time_period_grain_check CHECK ((grain = ANY (ARRAY['day'::text, 'month'::text, 'quarter'::text, 'fall'::text, 'fiscal_year'::text, 'year'::text])))
);


--
-- Name: university_report; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.university_report (
    report_id integer NOT NULL,
    institution_id integer NOT NULL,
    source_id integer NOT NULL,
    report_kind text NOT NULL,
    CONSTRAINT university_report_report_kind_check CHECK ((report_kind = ANY (ARRAY['enrollment'::text, 'intake'::text])))
);


--
-- Name: visa_issuance; Type: TABLE; Schema: research; Owner: -
--

CREATE TABLE research.visa_issuance (
    nationality_geo_id integer NOT NULL,
    period_id integer NOT NULL,
    visa_class text NOT NULL,
    issued integer NOT NULL,
    source_id integer NOT NULL,
    CONSTRAINT visa_issuance_issued_check CHECK ((issued >= 0))
);


--
-- Name: college_labor college_labor_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.college_labor
    ADD CONSTRAINT college_labor_pkey PRIMARY KEY (geo_id, period_id, industry, ownership, source_id);


--
-- Name: comment_theme comment_theme_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.comment_theme
    ADD CONSTRAINT comment_theme_pkey PRIMARY KEY (event_id, comment_id, theme_id);


--
-- Name: employment employment_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.employment
    ADD CONSTRAINT employment_pkey PRIMARY KEY (geo_id, period_id, series_code, source_id);


--
-- Name: event_comment_label event_comment_label_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.event_comment_label
    ADD CONSTRAINT event_comment_label_pkey PRIMARY KEY (event_id, comment_id);


--
-- Name: event_post event_post_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.event_post
    ADD CONSTRAINT event_post_pkey PRIMARY KEY (event_id, post_id);


--
-- Name: geo_unit geo_unit_geo_type_geo_code_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.geo_unit
    ADD CONSTRAINT geo_unit_geo_type_geo_code_key UNIQUE (geo_type, geo_code);


--
-- Name: geo_unit geo_unit_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.geo_unit
    ADD CONSTRAINT geo_unit_pkey PRIMARY KEY (geo_id);


--
-- Name: h1b_employer_summary h1b_employer_summary_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.h1b_employer_summary
    ADD CONSTRAINT h1b_employer_summary_pkey PRIMARY KEY (summary_id);


--
-- Name: h1b_lca h1b_lca_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.h1b_lca
    ADD CONSTRAINT h1b_lca_pkey PRIMARY KEY (case_number);


--
-- Name: i94_arrival i94_arrival_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.i94_arrival
    ADD CONSTRAINT i94_arrival_pkey PRIMARY KEY (residence_geo_id, period_id, visa_group, source_id);


--
-- Name: indicator_measure indicator_measure_measure_code_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_measure
    ADD CONSTRAINT indicator_measure_measure_code_key UNIQUE (measure_code);


--
-- Name: indicator_measure indicator_measure_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_measure
    ADD CONSTRAINT indicator_measure_pkey PRIMARY KEY (measure_id);


--
-- Name: indicator_observation indicator_observation_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_observation
    ADD CONSTRAINT indicator_observation_pkey PRIMARY KEY (observation_id);


--
-- Name: institution_enrollment institution_enrollment_institution_id_period_id_academic_le_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_enrollment
    ADD CONSTRAINT institution_enrollment_institution_id_period_id_academic_le_key UNIQUE (institution_id, period_id, academic_level, country_scope, measure, source_id);


--
-- Name: institution_enrollment institution_enrollment_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_enrollment
    ADD CONSTRAINT institution_enrollment_pkey PRIMARY KEY (observation_id);


--
-- Name: institution_intake institution_intake_institution_id_period_id_cohort_academic_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_intake
    ADD CONSTRAINT institution_intake_institution_id_period_id_cohort_academic_key UNIQUE (institution_id, period_id, cohort, academic_level, country_scope, metric, source_id);


--
-- Name: institution_intake institution_intake_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_intake
    ADD CONSTRAINT institution_intake_pkey PRIMARY KEY (observation_id);


--
-- Name: institution institution_ipeds_unitid_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution
    ADD CONSTRAINT institution_ipeds_unitid_key UNIQUE (ipeds_unitid);


--
-- Name: institution institution_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution
    ADD CONSTRAINT institution_pkey PRIMARY KEY (institution_id);


--
-- Name: institution_zip institution_zip_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_zip
    ADD CONSTRAINT institution_zip_pkey PRIMARY KEY (institution_id, zcta_geo_id);


--
-- Name: policy_event policy_event_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.policy_event
    ADD CONSTRAINT policy_event_pkey PRIMARY KEY (event_id);


--
-- Name: policy_event policy_event_source_record_id_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.policy_event
    ADD CONSTRAINT policy_event_source_record_id_key UNIQUE (source_record_id);


--
-- Name: policy_event_window policy_event_window_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.policy_event_window
    ADD CONSTRAINT policy_event_window_pkey PRIMARY KEY (event_id, window_name);


--
-- Name: population population_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.population
    ADD CONSTRAINT population_pkey PRIMARY KEY (county_geo_id, period_id, source_id);


--
-- Name: reddit_comment reddit_comment_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.reddit_comment
    ADD CONSTRAINT reddit_comment_pkey PRIMARY KEY (comment_id);


--
-- Name: reddit_comment reddit_comment_post_id_comment_id_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.reddit_comment
    ADD CONSTRAINT reddit_comment_post_id_comment_id_key UNIQUE (post_id, comment_id);


--
-- Name: reddit_post reddit_post_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.reddit_post
    ADD CONSTRAINT reddit_post_pkey PRIMARY KEY (post_id);


--
-- Name: rent_index rent_index_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.rent_index
    ADD CONSTRAINT rent_index_pkey PRIMARY KEY (zcta_geo_id, period_id, source_id);


--
-- Name: research_funding research_funding_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.research_funding
    ADD CONSTRAINT research_funding_pkey PRIMARY KEY (institution_id, period_id, agency_group, source_id);


--
-- Name: sevis_students sevis_students_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.sevis_students
    ADD CONSTRAINT sevis_students_pkey PRIMARY KEY (geo_id, period_id, measure_code, source_id);


--
-- Name: source_dataset source_dataset_name_release_or_accessed_at_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.source_dataset
    ADD CONSTRAINT source_dataset_name_release_or_accessed_at_key UNIQUE (name, release_or_accessed_at);


--
-- Name: source_dataset source_dataset_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.source_dataset
    ADD CONSTRAINT source_dataset_pkey PRIMARY KEY (source_id);


--
-- Name: theme theme_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.theme
    ADD CONSTRAINT theme_pkey PRIMARY KEY (theme_id);


--
-- Name: theme theme_theme_name_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.theme
    ADD CONSTRAINT theme_theme_name_key UNIQUE (theme_name);


--
-- Name: time_period time_period_label_grain_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.time_period
    ADD CONSTRAINT time_period_label_grain_key UNIQUE (label, grain);


--
-- Name: time_period time_period_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.time_period
    ADD CONSTRAINT time_period_pkey PRIMARY KEY (period_id);


--
-- Name: university_report university_report_institution_id_source_id_report_kind_key; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.university_report
    ADD CONSTRAINT university_report_institution_id_source_id_report_kind_key UNIQUE (institution_id, source_id, report_kind);


--
-- Name: university_report university_report_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.university_report
    ADD CONSTRAINT university_report_pkey PRIMARY KEY (report_id);


--
-- Name: visa_issuance visa_issuance_pkey; Type: CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.visa_issuance
    ADD CONSTRAINT visa_issuance_pkey PRIMARY KEY (nationality_geo_id, period_id, visa_class, source_id);


--
-- Name: h1b_decision_date; Type: INDEX; Schema: research; Owner: -
--

CREATE INDEX h1b_decision_date ON research.h1b_lca USING btree (decision_date);


--
-- Name: indicator_geo_key; Type: INDEX; Schema: research; Owner: -
--

CREATE UNIQUE INDEX indicator_geo_key ON research.indicator_observation USING btree (geo_id, period_id, measure_id, source_id) WHERE (geo_id IS NOT NULL);


--
-- Name: indicator_geo_lookup; Type: INDEX; Schema: research; Owner: -
--

CREATE INDEX indicator_geo_lookup ON research.indicator_observation USING btree (measure_id, geo_id, period_id);


--
-- Name: indicator_institution_key; Type: INDEX; Schema: research; Owner: -
--

CREATE UNIQUE INDEX indicator_institution_key ON research.indicator_observation USING btree (institution_id, period_id, measure_id, source_id) WHERE (institution_id IS NOT NULL);


--
-- Name: indicator_institution_lookup; Type: INDEX; Schema: research; Owner: -
--

CREATE INDEX indicator_institution_lookup ON research.indicator_observation USING btree (measure_id, institution_id, period_id);


--
-- Name: reddit_comment_post_date; Type: INDEX; Schema: research; Owner: -
--

CREATE INDEX reddit_comment_post_date ON research.reddit_comment USING btree (post_id, posted_utc);


--
-- Name: student_exposure_geo_key; Type: INDEX; Schema: research; Owner: -
--

CREATE UNIQUE INDEX student_exposure_geo_key ON research.student_exposure USING btree (geo_id, period_id, measure_code, source_id) WHERE (geo_id IS NOT NULL);


--
-- Name: student_exposure_institution_key; Type: INDEX; Schema: research; Owner: -
--

CREATE UNIQUE INDEX student_exposure_institution_key ON research.student_exposure USING btree (institution_id, period_id, measure_code, source_id) WHERE (institution_id IS NOT NULL);


--
-- Name: college_labor college_labor_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.college_labor
    ADD CONSTRAINT college_labor_geo_id_fkey FOREIGN KEY (geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: college_labor college_labor_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.college_labor
    ADD CONSTRAINT college_labor_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: college_labor college_labor_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.college_labor
    ADD CONSTRAINT college_labor_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: comment_theme comment_theme_event_id_comment_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.comment_theme
    ADD CONSTRAINT comment_theme_event_id_comment_id_fkey FOREIGN KEY (event_id, comment_id) REFERENCES research.event_comment_label(event_id, comment_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: comment_theme comment_theme_theme_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.comment_theme
    ADD CONSTRAINT comment_theme_theme_id_fkey FOREIGN KEY (theme_id) REFERENCES research.theme(theme_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: employment employment_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.employment
    ADD CONSTRAINT employment_geo_id_fkey FOREIGN KEY (geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: employment employment_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.employment
    ADD CONSTRAINT employment_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: employment employment_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.employment
    ADD CONSTRAINT employment_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: event_comment_label event_comment_label_event_id_post_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.event_comment_label
    ADD CONSTRAINT event_comment_label_event_id_post_id_fkey FOREIGN KEY (event_id, post_id) REFERENCES research.event_post(event_id, post_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: event_comment_label event_comment_label_post_id_comment_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.event_comment_label
    ADD CONSTRAINT event_comment_label_post_id_comment_id_fkey FOREIGN KEY (post_id, comment_id) REFERENCES research.reddit_comment(post_id, comment_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: event_post event_post_event_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.event_post
    ADD CONSTRAINT event_post_event_id_fkey FOREIGN KEY (event_id) REFERENCES research.policy_event(event_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: event_post event_post_post_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.event_post
    ADD CONSTRAINT event_post_post_id_fkey FOREIGN KEY (post_id) REFERENCES research.reddit_post(post_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: geo_unit geo_unit_parent_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.geo_unit
    ADD CONSTRAINT geo_unit_parent_geo_id_fkey FOREIGN KEY (parent_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: h1b_employer_summary h1b_employer_summary_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.h1b_employer_summary
    ADD CONSTRAINT h1b_employer_summary_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: h1b_lca h1b_lca_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.h1b_lca
    ADD CONSTRAINT h1b_lca_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: i94_arrival i94_arrival_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.i94_arrival
    ADD CONSTRAINT i94_arrival_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: i94_arrival i94_arrival_residence_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.i94_arrival
    ADD CONSTRAINT i94_arrival_residence_geo_id_fkey FOREIGN KEY (residence_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: i94_arrival i94_arrival_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.i94_arrival
    ADD CONSTRAINT i94_arrival_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: indicator_observation indicator_observation_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_observation
    ADD CONSTRAINT indicator_observation_geo_id_fkey FOREIGN KEY (geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: indicator_observation indicator_observation_institution_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_observation
    ADD CONSTRAINT indicator_observation_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES research.institution(institution_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: indicator_observation indicator_observation_measure_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_observation
    ADD CONSTRAINT indicator_observation_measure_id_fkey FOREIGN KEY (measure_id) REFERENCES research.indicator_measure(measure_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: indicator_observation indicator_observation_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_observation
    ADD CONSTRAINT indicator_observation_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: indicator_observation indicator_observation_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.indicator_observation
    ADD CONSTRAINT indicator_observation_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution institution_county_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution
    ADD CONSTRAINT institution_county_geo_id_fkey FOREIGN KEY (county_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_enrollment institution_enrollment_institution_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_enrollment
    ADD CONSTRAINT institution_enrollment_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES research.institution(institution_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_enrollment institution_enrollment_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_enrollment
    ADD CONSTRAINT institution_enrollment_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_enrollment institution_enrollment_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_enrollment
    ADD CONSTRAINT institution_enrollment_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_intake institution_intake_institution_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_intake
    ADD CONSTRAINT institution_intake_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES research.institution(institution_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_intake institution_intake_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_intake
    ADD CONSTRAINT institution_intake_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_intake institution_intake_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_intake
    ADD CONSTRAINT institution_intake_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution institution_state_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution
    ADD CONSTRAINT institution_state_geo_id_fkey FOREIGN KEY (state_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_zip institution_zip_institution_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_zip
    ADD CONSTRAINT institution_zip_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES research.institution(institution_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: institution_zip institution_zip_zcta_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.institution_zip
    ADD CONSTRAINT institution_zip_zcta_geo_id_fkey FOREIGN KEY (zcta_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: policy_event policy_event_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.policy_event
    ADD CONSTRAINT policy_event_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: policy_event_window policy_event_window_event_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.policy_event_window
    ADD CONSTRAINT policy_event_window_event_id_fkey FOREIGN KEY (event_id) REFERENCES research.policy_event(event_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: population population_county_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.population
    ADD CONSTRAINT population_county_geo_id_fkey FOREIGN KEY (county_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: population population_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.population
    ADD CONSTRAINT population_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: population population_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.population
    ADD CONSTRAINT population_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: reddit_comment reddit_comment_parent_comment_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.reddit_comment
    ADD CONSTRAINT reddit_comment_parent_comment_id_fkey FOREIGN KEY (parent_comment_id) REFERENCES research.reddit_comment(comment_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: reddit_comment reddit_comment_post_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.reddit_comment
    ADD CONSTRAINT reddit_comment_post_id_fkey FOREIGN KEY (post_id) REFERENCES research.reddit_post(post_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: reddit_comment reddit_comment_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.reddit_comment
    ADD CONSTRAINT reddit_comment_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: reddit_post reddit_post_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.reddit_post
    ADD CONSTRAINT reddit_post_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: rent_index rent_index_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.rent_index
    ADD CONSTRAINT rent_index_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: rent_index rent_index_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.rent_index
    ADD CONSTRAINT rent_index_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: rent_index rent_index_zcta_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.rent_index
    ADD CONSTRAINT rent_index_zcta_geo_id_fkey FOREIGN KEY (zcta_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: research_funding research_funding_institution_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.research_funding
    ADD CONSTRAINT research_funding_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES research.institution(institution_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: research_funding research_funding_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.research_funding
    ADD CONSTRAINT research_funding_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: research_funding research_funding_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.research_funding
    ADD CONSTRAINT research_funding_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sevis_students sevis_students_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.sevis_students
    ADD CONSTRAINT sevis_students_geo_id_fkey FOREIGN KEY (geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sevis_students sevis_students_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.sevis_students
    ADD CONSTRAINT sevis_students_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sevis_students sevis_students_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.sevis_students
    ADD CONSTRAINT sevis_students_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: student_exposure student_exposure_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.student_exposure
    ADD CONSTRAINT student_exposure_geo_id_fkey FOREIGN KEY (geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: student_exposure student_exposure_institution_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.student_exposure
    ADD CONSTRAINT student_exposure_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES research.institution(institution_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: student_exposure student_exposure_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.student_exposure
    ADD CONSTRAINT student_exposure_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: student_exposure student_exposure_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.student_exposure
    ADD CONSTRAINT student_exposure_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: university_report university_report_institution_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.university_report
    ADD CONSTRAINT university_report_institution_id_fkey FOREIGN KEY (institution_id) REFERENCES research.institution(institution_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: university_report university_report_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.university_report
    ADD CONSTRAINT university_report_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: visa_issuance visa_issuance_nationality_geo_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.visa_issuance
    ADD CONSTRAINT visa_issuance_nationality_geo_id_fkey FOREIGN KEY (nationality_geo_id) REFERENCES research.geo_unit(geo_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: visa_issuance visa_issuance_period_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.visa_issuance
    ADD CONSTRAINT visa_issuance_period_id_fkey FOREIGN KEY (period_id) REFERENCES research.time_period(period_id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: visa_issuance visa_issuance_source_id_fkey; Type: FK CONSTRAINT; Schema: research; Owner: -
--

ALTER TABLE ONLY research.visa_issuance
    ADD CONSTRAINT visa_issuance_source_id_fkey FOREIGN KEY (source_id) REFERENCES research.source_dataset(source_id) DEFERRABLE INITIALLY DEFERRED;


--
-- PostgreSQL database dump complete
--

\unrestrict ghwenZjGEbaU1VgTzG0UZfMcfhYDBpbzc6nsyuWINpV4eGiRxh3LZ5hgkDYd91O
