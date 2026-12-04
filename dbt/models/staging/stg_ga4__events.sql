-- One row per GA4 event, with only the columns I use downstream.
-- I build this as a table so the big public source is scanned once per run; every later
-- model reads this narrow copy instead. I cluster rather than partition it: the BigQuery sandbox
-- expires partitions older than 60 days, which silently empties a table of 2020-2021 dates.
{{ config(
    materialized='table',
    cluster_by=['event_name', 'session_key']
) }}

with source as (

    select *
    from {{ source('ga4', 'events') }}
    where _table_suffix between '{{ var("start_date") }}' and '{{ var("end_date") }}'

)

select
    parse_date('%Y%m%d', event_date)                                            as event_date,
    timestamp_micros(event_timestamp)                                           as event_ts,
    event_name,
    user_pseudo_id,
    (select value.int_value from unnest(event_params) where key = 'ga_session_id')     as ga_session_id,
    (select value.int_value from unnest(event_params) where key = 'ga_session_number') as ga_session_number,
    concat(user_pseudo_id, '-', cast((select value.int_value from unnest(event_params) where key = 'ga_session_id') as string)) as session_key,
    device.category                                                             as device_category,
    geo.country                                                                 as country,
    (select value.string_value from unnest(event_params) where key = 'source')  as event_source,
    (select value.string_value from unnest(event_params) where key = 'medium')  as event_medium,
    ecommerce.transaction_id                                                    as transaction_id,
    ecommerce.purchase_revenue                                                  as purchase_revenue,
    (select sum(i.item_revenue) from unnest(items) as i)                        as item_revenue
from source
