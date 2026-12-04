-- Fails if any step has more sessions than the step before it, in any segment.
select *
from {{ ref('mart_funnel') }}
where sessions_reached > previous_step_sessions
