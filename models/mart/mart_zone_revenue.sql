{{ config(
    materialized='table'
) }}

-- Mart 集市层：一行 = 一个上车区域，面向分析的宽表 + 窗口排名
-- 上游：dws_daily_zone_trips（DWS 日区域汇总）
with zone_daily as (
    select * from {{ ref('dws_daily_zone_trips') }}
),

zone_total as (
    select
        pickup_location_id,
        SUM(trip_cnt) AS total_trips,
        ROUND(SUM(total_revenue), 2) AS total_revenue,
        ROUND(AVG(avg_distance), 2) AS avg_distance,
        ROUND(AVG(avg_tip), 2) AS avg_tip
    from zone_daily
    group by pickup_location_id
)

select
    pickup_location_id,
    total_trips,
    total_revenue,
    avg_distance,
    avg_tip,
    ROW_NUMBER() OVER (ORDER BY total_trips DESC) AS cnt_rank,
    RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank,
    ROUND(SUM(total_revenue) OVER (ORDER BY total_revenue DESC), 2) AS cum_revenue,
    ROUND(total_revenue / SUM(total_revenue) OVER (), 4) AS revenue_share
from zone_total
order by cnt_rank
