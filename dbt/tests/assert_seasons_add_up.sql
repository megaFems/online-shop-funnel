-- Fails if the three seasons don't add up to the whole analysis window at every step.
with season_total as (
    select step_number, sum(sessions_reached) as reached
    from {{ ref('mart_funnel') }}
    where segment_type = 'Season'
    group by step_number
),
whole as (
    select step_number, sessions_reached as reached
    from {{ ref('mart_funnel') }}
    where segment_type = 'All'
)
select w.step_number, w.reached as whole_window, s.reached as seasons_summed
from whole as w
left join season_total as s using (step_number)
where s.reached is null or s.reached != w.reached
