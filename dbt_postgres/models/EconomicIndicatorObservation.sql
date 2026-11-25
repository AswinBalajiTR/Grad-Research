select
    o.observation_id,
    m.measure_code,
    m.display_name as measure_name,
    m.unit,
    m.frequency,
    p.label as period,
    p.grain as period_grain,
    g.geo_type,
    g.geo_code,
    g.geo_name,
    i.ipeds_unitid,
    i.name as institution_name,
    o.value,
    o.quality_flag,
    s.source_url
from {{ source('research', 'IndicatorObservation') }} o
join {{ source('research', 'IndicatorMeasure') }} m on m.measure_id = o.measure_id
join {{ source('research', 'Calendar') }} p on p.period_id = o.period_id
left join {{ source('research', 'Location') }} g on g.geo_id = o.geo_id
left join {{ source('research', 'Institution') }} i on i.institution_id = o.institution_id
join {{ source('research', 'SourceDataset') }} s on s.source_id = o.source_id
