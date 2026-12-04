-- "What if we fixed it?" One row per period and step-to-step move (view -> cart, ...).
-- period is "All 10 weeks" or one season (Holiday peak, Christmas lull, January), so I can show
-- whether the ranking of moves holds outside the holiday rush.
--
-- Headline yardstick: a flat +5 percentage points on every move. If each move kept 5 more
-- sessions out of every 100, how many extra purchases and how much revenue would follow?
-- The same lever on every move makes the moves fair to compare; rank_plus_5pts orders them.
--
-- For a move from step k to step k+1:
--   extra sessions at k+1 = sessions at k x 0.05 (capped so the rate can't pass 100%)
--   those extra sessions buy at the same rate as today's sessions at k+1 and spend the same
--   average revenue per buying session.
--
-- Second view, a reality check: the best rate a real device x channel segment already achieves
-- on that move (benchmark_rate), using only segments with a known, genuine channel and at least
-- var('min_benchmark_sessions') sessions at step k. The store's own site is left out because its
-- visits are a tracking glitch. Both are estimates over the 10-week analysis window (or one
-- season of it), not forecasts.
with windowed as (

    select * from {{ ref('fct_sessions') }}
    where in_analysis_window

),

sessions as (

    select 'All 10 weeks' as period, * from windowed
    union all
    select season as period, * from windowed

),

moves as (

    select step_number as from_step, step_number + 1 as to_step
    from unnest(generate_array(1, 5)) as step_number

),

overall as (

    select
        s.period,
        m.from_step,
        m.to_step,
        countif(s.furthest_step >= m.from_step)                        as sessions_at_step,
        countif(s.furthest_step >= m.to_step)                          as sessions_at_next,
        countif(s.furthest_step >= m.to_step and s.furthest_step = 6)  as buyers_from_next
    from sessions as s
    cross join moves as m
    group by 1, 2, 3

),

segment_rates as (

    select
        s.period,
        m.from_step,
        s.device_category,
        s.channel,
        countif(s.furthest_step >= m.from_step) as sessions_at_step,
        safe_divide(countif(s.furthest_step >= m.to_step), countif(s.furthest_step >= m.from_step)) as rate
    from sessions as s
    cross join moves as m
    where s.channel not in ('Not recorded', 'Hidden in sample', 'Other', "Store's own site")
    group by 1, 2, 3, 4
    having sessions_at_step >= {{ var('min_benchmark_sessions') }}

),

benchmark as (

    select
        period,
        from_step,
        array_agg(struct(rate, device_category, channel) order by rate desc limit 1)[offset(0)] as best
    from segment_rates
    group by period, from_step

),

buyer_value as (

    select period, safe_divide(sum(revenue), countif(furthest_step = 6)) as revenue_per_buying_session
    from sessions
    group by period

),

names as (

    select * from unnest([
        struct(1 as n, 'View item' as name), struct(2, 'Add to cart'), struct(3, 'Begin checkout'),
        struct(4, 'Add shipping info'), struct(5, 'Add payment info'), struct(6, 'Purchase')
    ])

),

calc as (

    select
        o.period,
        o.from_step,
        o.to_step,
        concat(nf.name, ' -> ', nt.name)                          as move,
        o.sessions_at_step,
        o.sessions_at_next,
        o.sessions_at_step - o.sessions_at_next                   as sessions_lost,
        safe_divide(o.sessions_at_next, o.sessions_at_step)       as current_rate,
        safe_divide(o.buyers_from_next, o.sessions_at_next)       as purchase_rate_from_next,
        b.best.rate                                               as benchmark_rate,
        concat(b.best.device_category, ' / ', b.best.channel)     as benchmark_segment,
        v.revenue_per_buying_session
    from overall as o
    -- A season may have no segment big enough to benchmark; it then keeps a null benchmark.
    left join benchmark as b using (period, from_step)
    join names as nf on nf.n = o.from_step
    join names as nt on nt.n = o.to_step
    join buyer_value as v using (period)

)

select
    *,
    rank() over (partition by period order by sessions_at_step * (least(current_rate + 0.05, 1) - current_rate)
        * purchase_rate_from_next * revenue_per_buying_session desc)              as rank_plus_5pts,
    greatest(benchmark_rate - current_rate, 0)                                    as gap_to_benchmark,
    sessions_at_step * greatest(benchmark_rate - current_rate, 0)
        * purchase_rate_from_next                                                 as extra_purchases_benchmark,
    sessions_at_step * greatest(benchmark_rate - current_rate, 0)
        * purchase_rate_from_next * revenue_per_buying_session                    as extra_revenue_benchmark,
    sessions_at_step * (least(current_rate + 0.05, 1) - current_rate)
        * purchase_rate_from_next                                                 as extra_purchases_plus_5pts,
    sessions_at_step * (least(current_rate + 0.05, 1) - current_rate)
        * purchase_rate_from_next * revenue_per_buying_session                    as extra_revenue_plus_5pts
from calc
