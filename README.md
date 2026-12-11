# dbt_learn — 出租车行程分层数仓（dbt + DuckDB）

基于纽约黄色出租车样本数据，用 dbt 搭出一套 **ODS → DWD → DWS → Mart** 分层数仓，覆盖明细清洗、主题汇总、分析宽表（排名 / 累计营收 / 营收占比），并配套数据质量测试与字段文档。

**技术栈**：Python · SQL · dbt · DuckDB · Airflow（调度示例）

## 一、分层架构

```
seeds/  贴源 CSV（ODS 原始数据）
  │  yellow_trips_sample.csv   16 笔行程
  │  location_dim.csv          8 个区域维表
  ▼
models/staging/  stg_taxi_trips      DWD 明细层（视图）
  │  一行一笔行程 · 只清洗规整，不做业务聚合 · 10 个字段
  ▼
models/dws/      dws_daily_zone_trips  DWS 汇总层（表）
  │  一行 = 上车日期 × 上车区域 · 单量 / 总营收 / 均里程 / 均小费
  ▼
models/mart/     mart_zone_revenue   Mart 集市层（表）
     一行一个区域 · 单量排名 / 营收排名 / 累计营收 / 营收占比
```

| 层级 | 粒度 | 聚合 | 物化 | 上游 |
|---|---|---|---|---|
| DWD `stg_taxi_trips` | 一行一笔行程 | 无 | view | seeds |
| DWS `dws_daily_zone_trips` | 一行一日期×区域 | 轻度聚合 | table | stg |
| Mart `mart_zone_revenue` | 一行一区域 | 跨天汇总 + 窗口函数 | table | dws |

## 二、目录结构

```
dbt_learn/
├── dbt_project.yml          # 项目配置：分层、物化默认值、目录映射
├── README.md                # 本文件
├── seeds/                   # 贴源数据（CSV）
│   ├── yellow_trips_sample.csv
│   └── location_dim.csv
├── models/
│   ├── sources.yml          # 上游数据源声明 + 新鲜度阈值（freshness）
│   ├── staging/             # DWD 明细
│   │   ├── stg_taxi_trips.sql
│   │   └── schema.yml       # 字段注释 + 数据测试
│   ├── dws/                 # DWS 汇总
│   │   ├── dws_daily_zone_trips.sql
│   │   ├── dws_daily_trip_summary.sql   # 增量模型演示
│   │   └── schema.yml
│   └── mart/                # Mart 集市
│       ├── mart_zone_revenue.sql
│       └── schema.yml
├── orchestration/           # 调度编排（Airflow DAG 示例）
│   └── dbt_daily_dag.py
├── tests/                   # Singular 独立测试 SQL
│   └── assert_amounts_non_negative.sql
├── analyses/  macros/  snapshots/   # dbt 标准目录（暂空）
└── code/                    # SQL 练习脚本
```

## 三、本地运行

前置：Python 解释器 + dbt-core + dbt-duckdb；profile 在 `~/.dbt/profiles.yml`（本地 DuckDB，无账号密码）。

```bash
# 1. 灌入种子数据（CSV 写入库表）
dbt seed

# 2. 检查上游数据源新鲜度（是否按时到位）
dbt source freshness

# 3. 构建全部模型（按依赖顺序）
dbt run

# 4. 跑数据质量测试（not_null / unique / accepted_values / relationships + 独立断言）
dbt test

# 5. 生成文档站点（target/docs 下，可起本地服务查看血缘图）
dbt docs generate
dbt docs serve
```

## 四、调度编排（现场落地）

`orchestration/dbt_daily_dag.py` 是一个 Airflow DAG 示例：每天定时按 `seed → run → test` 顺序跑 dbt。

- **分工**：调度器负责定时、顺序、重试、告警；dbt 负责模型依赖拓扑与 SQL 执行。
- `dbt run` 内部已按 `ref()` 自动排序，调度器不用逐模型排依赖。
- **生产关注点**：上游数据到位后再触发；失败重试次数与超时；失败/延迟告警（邮件、IM）；产出分区与行数校验；连接与密钥通过调度器注入，不写进代码。
- 现场调度可能是 Airflow、公司自研平台或 cron，核心思路一致：定时触发 dbt、按层执行、测试把关、异常告警。

## 五、模型编写约定（现场规范）

- **命名**：小写下划线；分层前缀 `stg_` / `dws_` / `mart_`；表名单数、见名知义。
- **引用上游**：一律用 `{{ ref('上游模型') }}`，不写死表名/文件路径；dbt 据此自动排依赖顺序。
- **分层职责**：
  - stg 只做字段挑选、类型规整、简单过滤，不聚合；
  - dws 按主题/维度做轻度汇总，指标在此沉淀；
  - mart 在 dws 之上做面向分析的加工（排名、占比、累计、关联维表）。
- **物化选择**：明细层用 view；汇总/集市用 table；数据量大、需增量时再评估 `incremental`。
- **测试（两类）**：
  - 通用断言（schema.yml）：主键 `not_null` + `unique`；枚举 `accepted_values`；外键 `relationships` 校验参照完整性。
  - 独立测试（`tests/*.sql`）：写预期返回 0 行的业务断言，如金额非负、单量不为 0。
- **新鲜度**：上游 source 在 `sources.yml` 配 `freshness` 阈值，`dbt source freshness` 监控上游批处理是否按时交付。
- **注释**：模型与字段含义写在各层 `schema.yml`，随代码一起评审。

## 六、数据字段（stg_taxi_trips）

| 字段 | 类型 | 含义 |
|---|---|---|
| vendor_id | INTEGER | 供应商 ID（1=CMT, 2=VTS） |
| pickup_datetime | TIMESTAMP | 上车时间 |
| dropoff_datetime | TIMESTAMP | 下车时间 |
| pickup_location_id | INTEGER | 上车区域 ID |
| dropoff_location_id | INTEGER | 下车区域 ID |
| passenger_count | INTEGER | 乘客数 |
| trip_distance | DOUBLE | 行驶里程（英里） |
| fare_amount | DOUBLE | 车费（美元） |
| tip_amount | DOUBLE | 小费（美元） |
| total_amount | DOUBLE | 合计金额（美元） |
