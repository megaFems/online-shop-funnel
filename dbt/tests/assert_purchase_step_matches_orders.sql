-- Fails if the funnel's purchase count disagrees with the sessions that have at least one order.
with funnel as (
    select sessions_reached
    from {{ ref('mart_funnel') }}
    where segment_type = 'All' and step_number = 6
),
orders as (
    select countif(orders > 0) as sessions_with_orders
    from {{ ref('fct_sessions') }}
    where in_analysis_window
)
select *
from funnel cross join orders
where sessions_reached != sessions_with_orders
