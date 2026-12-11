SELECT
    CASE
        WHEN fare_amount > 20 THEN '高档'
        WHEN fare_amount > 10 THEN '中档'
        ELSE '低档'
    END AS price_level,
    COUNT(*) AS trip_cnt
FROM stg_taxi_trips
WHERE passenger_count >= 1
GROUP BY price_level
ORDER BY trip_cnt DESC;


