from __future__ import annotations

import logging
from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook
from airflow.operators.trigger_dagrun import TriggerDagRunOperator


POSTGRES_CONN_ID = "postgres_brasileirao"
SCHEMAS_ORIGEM = ["dbt_dev_analytics", "analytics"]
SCHEMA_DESTINO = "public"


default_args = {
    "owner": "brasileirao-team",
    "depends_on_past": False,
    "start_date": datetime(2025, 1, 5),
    "email_on_failure": False,
    "email_on_retry": False,
    "retries": 1,
    "retry_delay": timedelta(minutes=5),
}


dag = DAG(
    dag_id="sync_analytics_to_public",
    default_args=default_args,
    description="Copia todas as tabelas do schema analytics para public após o dbt_daily",
    schedule="@daily",
    catchup=False,
    max_active_runs=1,
    tags=["brasileirao", "sync", "dbt"],
)


def copiar_tabelas_para_public(**context) -> None:
    hook = PostgresHook(postgres_conn_id=POSTGRES_CONN_ID)

    for schema in SCHEMAS_ORIGEM:
        logging.info(f"Iniciando cópia do schema {schema} para {SCHEMA_DESTINO}")

        sql_tabelas = f"""
            SELECT table_name
            FROM information_schema.tables
            WHERE table_schema = '{schema}'
              AND table_type = 'BASE TABLE'
            ORDER BY table_name
        """

        tabelas = [row[0] for row in hook.get_records(sql_tabelas)]

        for tabela in tabelas:
            logging.info(f"Sincronizando tabela: {schema}.{tabela} -> {SCHEMA_DESTINO}.{tabela}")

            # Recria a tabela no public a partir da origem
            hook.run(f"DROP TABLE IF EXISTS {SCHEMA_DESTINO}.{tabela}")
            hook.run(
                f"CREATE TABLE {SCHEMA_DESTINO}.{tabela} AS SELECT * FROM {schema}.{tabela}"
            )

            count_origem = hook.get_first(f"SELECT COUNT(*) FROM {schema}.{tabela}")[0]
            count_public = hook.get_first(f"SELECT COUNT(*) FROM {SCHEMA_DESTINO}.{tabela}")[0]

            logging.info(
                f"Tabela {tabela} copiada. Registros origem: {count_origem}, public: {count_public}"
            )

            if count_origem != count_public:
                raise Exception(
                    f"Divergência de contagem em {tabela}: origem={count_origem} public={count_public}"
                )


rodar_dbt = TriggerDagRunOperator(
    task_id="rodar_dbt_daily",
    trigger_dag_id="dbt_daily",
    wait_for_completion=True,
    poke_interval=60,
    reset_dag_run=True,
    dag=dag,
)


sync_public = PythonOperator(
    task_id="sincronizar_para_public",
    python_callable=copiar_tabelas_para_public,
    dag=dag,
)


rodar_dbt >> sync_public


