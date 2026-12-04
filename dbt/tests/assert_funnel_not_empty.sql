-- Fails if the funnel has no product viewers or no buyers, which would mean an empty build.
select *
from {{ ref('mart_funnel') }}
where segment_type = 'All'
  and step_number in (1, 6)
  and sessions_reached = 0
