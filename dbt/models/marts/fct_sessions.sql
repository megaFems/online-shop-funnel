-- One row per session, with orders, revenue, and the season it falls in.
-- I keep every session here, flagged with in_analysis_window, so the gaps at the edges of the
-- sample stay visible; the funnel and recovery marts use only the flagged sessions.
with orders as (

    select
        session_key,
        count(*)           as orders,
        sum(order_revenue) as revenue
    from {{ ref('int_purchases') }}
    group by session_key

)

select
    s.*,
    s.session_date between date('{{ var("analysis_start") }}') and date('{{ var("analysis_end") }}')
        as in_analysis_window,
    case
        when s.session_date <  date('{{ var("analysis_start") }}')       then null
        when s.session_date >  date('{{ var("analysis_end") }}')         then null
        when s.session_date <  date('{{ var("christmas_lull_start") }}') then 'Holiday peak'
        when s.session_date <  date('{{ var("january_start") }}')        then 'Christmas lull'
        else 'January'
    end as season,
    s.furthest_step >= 1 as reached_view_item,
    s.furthest_step >= 2 as reached_add_to_cart,
    s.furthest_step >= 3 as reached_begin_checkout,
    s.furthest_step >= 4 as reached_add_shipping_info,
    s.furthest_step >= 5 as reached_add_payment_info,
    s.furthest_step >= 6 as reached_purchase,
    coalesce(o.orders, 0)  as orders,
    coalesce(o.revenue, 0) as revenue
from {{ ref('int_sessions') }} as s
left join orders as o using (session_key)
