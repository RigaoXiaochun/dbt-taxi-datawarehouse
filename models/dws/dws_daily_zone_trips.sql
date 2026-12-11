{{ config(
    materialized='table'
) }}

-- DWS 汇总层：一行 = 一个上车日期 × 一个上车区域
-- 上游：stg_taxi_trips（DWD 明细）
with source as (
    select * from {{ ref('stg_taxi_trips') }}
),

zone_daily as (
    select
        DATE(pickup_datetime) AS trip_date,
        pickup_location_id,
        COUNT(*) AS trip_cnt,
        ROUND(SUM(total_amount), 2) AS total_revenue,
        ROUND(AVG(trip_distance), 2) AS avg_distance,
        ROUND(AVG(tip_amount), 2) AS avg_tip
    from source
    group by DATE(pickup_datetime), pickup_location_id
)

select * from zone_daily
