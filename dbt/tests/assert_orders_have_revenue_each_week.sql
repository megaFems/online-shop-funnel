-- Fails if, in any week of the analysis window, too many orders were recorded without revenue.
-- This is how the broken last week of January showed up; the check keeps it from coming back.
select
    date_trunc(purchase_date, week(monday))       as week,
    count(*)                                      as orders,
    countif(order_revenue = 0)                    as orders_without_revenue
from {{ ref('int_purchases') }}
where purchase_date between date('{{ var("analysis_start") }}') and date('{{ var("analysis_end") }}')
group by week
having countif(order_revenue = 0) > {{ var('max_orders_without_revenue') }} * count(*)
