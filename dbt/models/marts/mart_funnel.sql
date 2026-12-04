-- Funnel counts in long format: one row per segment and step, for the 10-week analysis window.
-- segment_type is All, Season, Device, Channel, Country or Week, so one table feeds every
-- funnel chart.
with sessions as (

    select * from {{ ref('fct_sessions') }}
    where in_analysis_window

),

top_countries as (

    select country
    from sessions
    group by country
    order by count(*) desc
    limit {{ var('top_countries') }}

),

segmented as (

    select 'All' as segment_type, 'All sessions' as segment, furthest_step, revenue from sessions
    union all
    select 'Season', season, furthest_step, revenue from sessions
    union all
    select 'Device', device_category, furthest_step, revenue from sessions
    union all
    select 'Channel', channel, furthest_step, revenue from sessions
    union all
    select 'Country',
           if(country in (select country from top_countries), country, 'Other countries'),
           furthest_step, revenue
    from sessions
    union all
    select 'Week', cast(session_week as string), furthest_step, revenue from sessions

),

steps as (

    select * from unnest([
        struct(1 as step_number, 'View item' as step_name),
        struct(2, 'Add to cart'),
        struct(3, 'Begin checkout'),
        struct(4, 'Add shipping info'),
        struct(5, 'Add payment info'),
        struct(6, 'Purchase')
    ])

),

counts as (

    select
        g.segment_type,
        g.segment,
        st.step_number,
        st.step_name,
        countif(g.furthest_step >= st.step_number) as sessions_reached,
        count(*)                                    as segment_sessions,
        sum(g.revenue)                              as segment_revenue
    from segmented as g
    cross join steps as st
    group by 1, 2, 3, 4

)

select
    segment_type,
    segment,
    step_number,
    step_name,
    sessions_reached,
    segment_sessions,
    segment_revenue,
    lag(sessions_reached) over w                                         as previous_step_sessions,
    lag(sessions_reached) over w - sessions_reached                      as dropped_from_previous,
    safe_divide(sessions_reached, lag(sessions_reached) over w)          as rate_from_previous,
    safe_divide(sessions_reached, first_value(sessions_reached) over w)  as rate_from_view_item
from counts
window w as (partition by segment_type, segment order by step_number)
