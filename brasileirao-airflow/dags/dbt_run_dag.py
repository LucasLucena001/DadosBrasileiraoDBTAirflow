from __future__ import annotations

from datetime import datetime

from airflow.decorators import dag
from airflow.models import Variable
from airflow.operators.python import PythonVirtualenvOperator


@dag(
    schedule="@daily",
    start_date=datetime(2025, 1, 1),
    catchup=False,
    tags=["dbt", "brasileirao"],
    default_args={"owner": "brasileirao-team", "retries": 1},
    description="Executa dbt deps/run/test diariamente",
)
def dbt_daily():
    dbt_project_dir = Variable.get("DBT_PROJECT_DIR", "/usr/local/airflow/include/dbt")
    dbt_target = Variable.get("DBT_TARGET", "dev")
    dbt_selector = Variable.get("DBT_SELECTOR", "teste_dbt_pipeline")

    def _dbt_build(dbt_project_dir: str, dbt_target: str, dbt_selector: str) -> None:
        import os
        import subprocess
        import sys

        env = {
            **os.environ,
            "DBT_PROFILES_DIR": dbt_project_dir,
            "DBT_TARGET": dbt_target,
        }

        # Caminho do executável dbt dentro do venv do operador
        dbt_bin = os.path.join(os.path.dirname(sys.executable), "dbt")

        cmds = [[dbt_bin, "deps"]]

        # Seletor especial: construir a mart com todos os predecessores (+)
        if dbt_selector.strip().lower() == "marts":
            cmds.extend([
                [dbt_bin, "run", "--target", dbt_target, "-s", "+path:models/marts"],
                [dbt_bin, "test", "--target", dbt_target, "-s", "path:models/marts"],
            ])
        else:
            cmds.extend([
                [dbt_bin, "run", "--target", dbt_target, "-s", dbt_selector],
                [dbt_bin, "test", "--target", dbt_target, "-s", dbt_selector],
            ])

        for cmd in cmds:
            subprocess.run(cmd, cwd=dbt_project_dir, check=True, env=env)

    dbt_build = PythonVirtualenvOperator(
        task_id="dbt_build",
        python_callable=_dbt_build,
        requirements=[
            "dbt-core==1.7.14",
            "dbt-postgres==1.7.14",
        ],
        system_site_packages=False,
        op_kwargs={
            "dbt_project_dir": dbt_project_dir,
            "dbt_target": dbt_target,
            "dbt_selector": dbt_selector,
        },
    )

    dbt_build


dbt_daily()


