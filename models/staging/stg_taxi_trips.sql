{{ config(
    materialized='view'
) }}

-- DWD 明细层：贴源清洗，只做字段挑选 / 规整 / 简单过滤，不做业务聚合
with source as (
    select * from {{ source('taxi', 'yellow_trips_sample') }}
),

renamed as (
    select
        vendor_id,
        pickup_datetime,
        dropoff_datetime,
        pickup_location_id,
        dropoff_location_id,
        passenger_count,
        trip_distance,
        fare_amount,
        tip_amount,
        total_amount
    from source
    where fare_amount > 0
)

select * from renamed
