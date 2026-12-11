"""
Airflow 调度示例：每日定时跑 dbt 管道（seed -> run -> test）。

现场说明：
- 调度器负责：定时、任务顺序、失败重试、告警；dbt 负责模型依赖拓扑与 SQL 执行。
- `dbt run` 内部已按 ref() 引用自动排序，这里不用逐模型排依赖。
- 实际接入时把 DBT_DIR 换成项目真实路径，连接/密钥通过 Airflow 连接或变量注入，不要写死。
"""

from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.bash import BashOperator

# 项目根目录（现场替换为真实路径）
DBT_DIR = "/opt/dbt/dbt_learn"

default_args = {
    "owner": "data-eng",
    "retries": 1,                 # 失败重试 1 次
    "retry_delay": timedelta(minutes=5),
}

with DAG(
    dag_id="dbt_daily_taxi",
    description="出租车行程数仓：每日 seed/run/test",
    start_date=datetime(2026, 1, 1),
    schedule="0 2 * * *",         # 每天 02:00 跑（cron 表达式）
    catchup=False,                # 不补跑历史区间
    default_args=default_args,
    tags=["dbt", "taxi"],
) as dag:

    dbt_seed = BashOperator(
        task_id="dbt_seed",
        bash_command=f"cd {DBT_DIR} && dbt seed",
    )

    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=f"cd {DBT_DIR} && dbt run",
    )

    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=f"cd {DBT_DIR} && dbt test",
    )

    # 依赖顺序：seed -> run -> test
    dbt_seed >> dbt_run >> dbt_test
