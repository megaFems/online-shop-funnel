-- Fails if any event falls outside the sample window set in dbt_project.yml.
select event_date
from {{ ref('stg_ga4__events') }}
where event_date < parse_date('%Y%m%d', '{{ var("start_date") }}')
   or event_date > parse_date('%Y%m%d', '{{ var("end_date") }}')
limit 10
