-- Fails if the staging table does not hold every source event in the window,
-- including the case where it is empty.
with source_count as (
    select count(*) as n
    from {{ source('ga4', 'events') }}
    where _table_suffix between '{{ var("start_date") }}' and '{{ var("end_date") }}'
),
staged_count as (
    select count(*) as n from {{ ref('stg_ga4__events') }}
)
select s.n as source_events, t.n as staged_events
from source_count as s cross join staged_count as t
where s.n != t.n or t.n = 0
