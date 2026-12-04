-- One row per session (one shopper, one sitting), keyed on user + GA4 session id.
-- furthest_step is the deepest funnel step the session reached:
-- 1 view_item, 2 add_to_cart, 3 begin_checkout, 4 add_shipping_info, 5 add_payment_info, 6 purchase.
-- I count a session as having passed every step up to its furthest one, because many shoppers
-- fill a cart in one visit and pay in a later one.
with events as (

    select
        *,
        case event_name
            when 'view_item'         then 1
            when 'add_to_cart'       then 2
            when 'begin_checkout'    then 3
            when 'add_shipping_info' then 4
            when 'add_payment_info'  then 5
            when 'purchase'          then 6
        end as funnel_step
    from {{ ref('stg_ga4__events') }}

),

sessions as (

    select
        session_key,
        any_value(user_pseudo_id)    as user_pseudo_id,
        any_value(ga_session_id)     as ga_session_id,
        max(ga_session_number)       as session_number,
        min(event_ts)                as session_start_at,
        any_value(device_category)   as device_category,
        any_value(country)           as country,
        -- Source and medium of the session: the first values recorded in it.
        array_agg(event_source ignore nulls order by event_ts limit 1)[safe_offset(0)] as source,
        array_agg(event_medium ignore nulls order by event_ts limit 1)[safe_offset(0)] as medium,
        coalesce(max(funnel_step), 0) as furthest_step
    from events
    group by session_key

)

select
    session_key,
    user_pseudo_id,
    ga_session_id,
    session_number,
    session_start_at,
    date(session_start_at)                          as session_date,
    date_trunc(date(session_start_at), week(monday)) as session_week,
    device_category,
    country,
    source,
    medium,
    -- Visits "referred" by the store's own domain are a tracking glitch (moving between the
    -- store's own pages restarts the visit), so I keep them apart from real referrals.
    -- A referral whose site Google hid can't be told apart from that glitch, so it stays hidden.
    case
        when medium is null                                   then 'Not recorded'
        when regexp_contains(lower(source), r'(^|\.)googlemerchandisestore\.com$')
                                                              then "Store's own site"
        when medium in ('<Other>', '(data deleted)')          then 'Hidden in sample'
        when medium = 'organic'                               then 'Organic search'
        when medium = 'cpc'                                   then 'Paid search'
        when medium = 'referral' and source in ('<Other>', '(data deleted)')
                                                              then 'Hidden in sample'
        when medium = 'referral'                              then 'Referral'
        when medium = '(none)'                                then 'Direct'
        else 'Other'
    end                                             as channel,
    furthest_step
from sessions
