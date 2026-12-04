-- Fails if order totals and summed item revenue differ by more than 1% overall.
-- I compare only orders where both values were recorded.
with totals as (
    select
        sum(purchase_revenue) as order_totals,
        sum(item_revenue)     as item_totals
    from {{ ref('int_purchases') }}
    where purchase_revenue is not null
      and item_revenue is not null
)
select *
from totals
where abs(order_totals - item_totals) > 0.01 * order_totals
