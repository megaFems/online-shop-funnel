-- One row per session, with orders and revenue. This is the base table for the report.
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
