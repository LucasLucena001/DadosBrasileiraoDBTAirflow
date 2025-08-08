from __future__ import annotations

from datetime import datetime
import os

from airflow.decorators import dag
from airflow.models import Variable
from airflow.operators.python import PythonVirtualenvOperator


@dag(
    schedule="@daily",
    start_date=datetime(2025, 1, 1),
    catchup=False,
    tags=["dbt", "mart", "publish"],
    default_args={"owner": "brasileirao-team", "retries": 1},
    description="Run dbt mart, test, and publish to public via transactional swap",
)
def dbt_publish_mart():
    """Pipeline único para rodar dbt (Mart), testar e publicar no schema public.

    Fluxo:
    1) dbt deps
    2) dbt run -s +path:models/marts
    3) dbt test -s path:models/marts
    4) dbt run-operation publish_mart_to_public

    Observações:
    - Usa BashOperator para cada passo.
    - A task de publish só roda se run e test passarem.
    - Idempotência: publish usa swap transacional por tabela (DROP/CREATE/RENAME) no public.
    """

    dbt_project_dir = Variable.get("DBT_PROJECT_DIR", "/usr/local/airflow/include/dbt")
    dbt_target = Variable.get("DBT_TARGET", "dev")

    def _run_dbt_step(dbt_project_dir: str, dbt_target: str, step: str) -> None:
        import os
        import subprocess
        import sys

        env = {**os.environ, "DBT_PROFILES_DIR": dbt_project_dir, "DBT_TARGET": dbt_target}
        dbt_bin = os.path.join(os.path.dirname(sys.executable), "dbt")

        if step == "deps":
            cmd = [dbt_bin, "deps"]
        elif step == "run_mart":
            cmd = [dbt_bin, "run", "--target", dbt_target, "-s", "+path:models/marts"]
        elif step == "test_mart":
            cmd = [dbt_bin, "test", "--target", dbt_target, "-s", "path:models/marts"]
        elif step == "publish":
            cmd = [dbt_bin, "run-operation", "publish_mart_to_public"]
        else:
            raise ValueError(f"Passo desconhecido: {step}")

        subprocess.run(cmd, cwd=dbt_project_dir, check=True, env=env)

    common_kwargs = {
        "python_callable": _run_dbt_step,
        "requirements": [
            "dbt-core==1.7.14",
            "dbt-postgres==1.7.14",
        ],
        "system_site_packages": False,
        "op_kwargs": {"dbt_project_dir": dbt_project_dir, "dbt_target": dbt_target},
    }

    dbt_deps = PythonVirtualenvOperator(task_id="dbt_deps", op_kwargs={**common_kwargs["op_kwargs"], "step": "deps"}, **{k: v for k, v in common_kwargs.items() if k != "op_kwargs"})
    dbt_run_mart = PythonVirtualenvOperator(task_id="dbt_run_mart", op_kwargs={**common_kwargs["op_kwargs"], "step": "run_mart"}, **{k: v for k, v in common_kwargs.items() if k != "op_kwargs"})
    dbt_test_mart = PythonVirtualenvOperator(task_id="dbt_test_mart", op_kwargs={**common_kwargs["op_kwargs"], "step": "test_mart"}, **{k: v for k, v in common_kwargs.items() if k != "op_kwargs"})
    dbt_publish = PythonVirtualenvOperator(task_id="dbt_publish_public", op_kwargs={**common_kwargs["op_kwargs"], "step": "publish"}, **{k: v for k, v in common_kwargs.items() if k != "op_kwargs"})

    dbt_deps >> dbt_run_mart >> dbt_test_mart >> dbt_publish


dbt_publish_mart()


