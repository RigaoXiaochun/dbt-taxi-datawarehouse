SELECT
    t.pickup_datetime,
    t.pickup_location_id,
    d.zone_name,
    d.borough,
    t.fare_amount
FROM stg_taxi_trips AS t
INNER JOIN location_dim AS d
    ON t.pickup_location_id = d.location_id
ORDER BY t.pickup_datetime;

SELECT
    d.location_id,
    d.zone_name,
    COUNT(t.total_amount) AS trip_cnt
FROM location_dim AS d          -- 维表当左表（d = dimension）
LEFT JOIN stg_taxi_trips AS t   -- 行程表当右表（t = trip）
    ON d.location_id = t.pickup_location_id
GROUP BY d.location_id, d.zone_name
ORDER BY d.location_id;


SELECT
    t.pickup_datetime,
    pu.zone_name AS pickup_zone,
    dp.zone_name AS dropoff_zone,
    t.total_amount
FROM stg_taxi_trips AS t
LEFT JOIN location_dim AS pu
    ON t.pickup_location_id = pu.location_id   -- 上车关联
LEFT JOIN location_dim AS dp
    ON t.dropoff_location_id = dp.location_id  -- 下车关联
ORDER BY t.pickup_datetime;