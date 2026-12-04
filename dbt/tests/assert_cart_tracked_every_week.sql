-- Fails if any week of the analysis window has product views but no add_to_cart events,
-- which is what the first two weeks of November look like.
select
    date_trunc(event_date, week(monday))   as week,
    countif(event_name = 'view_item')      as product_views,
    countif(event_name = 'add_to_cart')    as cart_adds
from {{ ref('stg_ga4__events') }}
where event_date between date('{{ var("analysis_start") }}') and date('{{ var("analysis_end") }}')
group by week
having countif(event_name = 'add_to_cart') = 0
