select
    e.observation_id,
    i.institution_id,
    i.ipeds_unitid,
    i.name as institution_name,
    p.label as period,
    p.grain as period_grain,
    e.academic_level,
    e.country_scope,
    e.measure,
    e.student_count,
    e.source_definition,
    e.quality_flag,
    s.source_url
from {{ source('research', 'InstitutionEnrollment') }} e
join {{ source('research', 'Institution') }} i on i.institution_id = e.institution_id
join {{ source('research', 'Calendar') }} p on p.period_id = e.period_id
join {{ source('research', 'SourceDataset') }} s on s.source_id = e.source_id
