select
    substr(decision_date, 1, 7) as decision_month,
    worksite_state,
    case_status,
    count(*) as lca_cases
from {{ source('research', 'H1BFiling') }}
where decision_date is not null
group by substr(decision_date, 1, 7), worksite_state, case_status
