with discussion as (
    select
        event_id,
        count(*) as labeled_comments,
        sum(case when sentiment = 'positive' then 1 else 0 end) as positive_comments,
        sum(case when sentiment = 'negative' then 1 else 0 end) as negative_comments,
        sum(case when sentiment = 'neutral' then 1 else 0 end) as neutral_comments,
        sum(case when sentiment = 'unclassifiable' then 1 else 0 end) as unclassifiable_comments
    from {{ source('research', 'EventCommentLabel') }}
    group by event_id
)
select
    e.event_id,
    e.title,
    e.topic,
    e.event_date,
    e.source_verified,
    s.source_url,
    coalesce(d.labeled_comments, 0) as labeled_comments,
    coalesce(d.positive_comments, 0) as positive_comments,
    coalesce(d.negative_comments, 0) as negative_comments,
    coalesce(d.neutral_comments, 0) as neutral_comments,
    coalesce(d.unclassifiable_comments, 0) as unclassifiable_comments
from {{ source('research', 'PolicyEvent') }} e
left join discussion d on d.event_id = e.event_id
left join {{ source('research', 'SourceDataset') }} s on s.source_id = e.source_id
