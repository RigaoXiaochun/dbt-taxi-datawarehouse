-- Singular test：车费 / 小费 / 合计金额不能为负。
-- 规则：本查询预期返回 0 行；一旦查出任意一行，即判定数据不通过。
select *
from {{ ref('stg_taxi_trips') }}
where fare_amount < 0
   or tip_amount < 0
   or total_amount < 0
