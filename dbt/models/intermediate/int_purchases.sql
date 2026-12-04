-- One row per order.
-- Some orders were recorded twice in the same session with the same amount (a tracking
-- double-fire), so I keep the first event per session and transaction id. Purchases with no
-- usable id ('(not set)' or null) can't be matched to each other, so I keep each one as recorded.
with purchases as (

    select
        session_key,
        user_pseudo_id,
        event_ts,
        event_date,
        nullif(transaction_id, '(not set)') as transaction_id,
        purchase_revenue,
        item_revenue
    from {{ ref('stg_ga4__events') }}
    where event_name = 'purchase'

),

ranked as (

    select
        *,
        row_number() over (
            partition by session_key, coalesce(transaction_id, cast(event_ts as string))
            order by event_ts
        ) as copy_number
    from purchases

)

select
    concat(session_key, '-', coalesce(transaction_id, cast(unix_micros(event_ts) as string))) as order_key,
    session_key,
    user_pseudo_id,
    transaction_id,
    event_ts   as purchased_at,
    event_date as purchase_date,
    purchase_revenue,
    item_revenue,
    -- Revenue I report: the order total, or the summed items when the total is missing.
    coalesce(purchase_revenue, item_revenue, 0) as order_revenue
from ranked
where copy_number = 1
