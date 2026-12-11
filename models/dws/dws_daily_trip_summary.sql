{{ config(
    materialized='incremental',
    unique_key='trip_date'
) }}

-- DWS 按日汇总（增量模型演示）：一行 = 一个上车日期
-- 首次运行全量建表；之后只追加库里还没有的日期，重复跑不重复插
with trips as (
    select * from {{ ref('stg_taxi_trips') }}
),

daily as (
    select
        date(pickup_datetime) as trip_date,
        count(*) as trip_cnt,
        round(sum(total_amount), 2) as total_revenue,
        round(avg(fare_amount), 2) as avg_fare
    from trips
    group by date(pickup_datetime)
)

select * from daily

{% if is_incremental() %}
    where trip_date not in (select trip_date from {{ this }})
{% endif %}
