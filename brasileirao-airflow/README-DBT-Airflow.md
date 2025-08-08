### Integração Airflow + dbt (Brasileirão)

#### Visão geral
Integração do projeto dbt com o Airflow para:
- Executar dbt diariamente (seletor configurável via variável).
- Sincronizar as tabelas geradas para o schema `public`.

#### Estrutura criada/alterada
- DAGs:
  - `dags/dbt_run_dag.py`
  - `dags/sync_to_public_dag.py`
  - (existente) `dags/brasileirao_sync_dag.py`
- Configuração do ambiente:
  - `Dockerfile` (paths do dbt; instalação de requirements)
  - `requirements.txt` (sem dbt global; dbt via venv por task)
  - `airflow_settings.yaml` (Connection + Variables)
- Projeto dbt embarcado:
  - `include/dbt/dbt_project.yml`
  - `include/dbt/profiles.yml` (conecta no Postgres do compose)
  - `include/dbt/models/**` (inclui `sources.yml` e ajustes)
  - `include/dbt/models/marts/core/teste_dbt_pipeline.sql`

---

### Conexões e Variáveis do Airflow
- Conexão `postgres_brasileirao`:
  - Host: `host.docker.internal`
  - Porta: `5433`
  - Database: `brasileirao_db`
  - Username: `brasileirao_user`
- Password: `${POSTGRES_PASSWORD}`
- Variáveis:
  - `DBT_PROJECT_DIR`: `/usr/local/airflow/include/dbt`
  - `DBT_TARGET`: `dev`
  - `DBT_SELECTOR`: `marts` (padrão; pode ser ajustado)

---

### DAG: dbt_daily
- Arquivo: `dags/dbt_run_dag.py`
- Schedule: `@daily`
- Task principal: `dbt_build` (PythonVirtualenvOperator)
  - Instala `dbt-core==1.7.14` e `dbt-postgres==1.7.14` no venv da task.
  - Executa:
    - `dbt deps`
    - Se `DBT_SELECTOR == "marts"`:
      - `dbt run -s +path:models/marts` (inclui predecessores: staging/intermediate)
      - `dbt test -s path:models/marts`
    - Caso contrário:
      - `dbt run -s {DBT_SELECTOR}`
      - `dbt test -s {DBT_SELECTOR}`

Notas
- Evita conflitos de dependências com o runtime do Airflow (dbt instalado por task).
- O seletor pode ser qualquer expressão válida do dbt (ex.: `state:modified+`, `+model_name`).

---

### DAG: sync_analytics_to_public
- Arquivo: `dags/sync_to_public_dag.py`
- Schedule: `@daily`
- Fluxo:
  1) `rodar_dbt_daily` (TriggerDagRunOperator)
     - Dispara a `dbt_daily` e aguarda a conclusão.
  2) `sincronizar_para_public` (PythonOperator)
     - Copia tabelas de `SCHEMAS_ORIGEM = ["dbt_dev_analytics", "analytics"]` para `public`.
     - Estratégia: `DROP TABLE IF EXISTS public.{tabela}` + `CREATE TABLE public.{tabela} AS SELECT * FROM {schema}.{tabela}`.
     - Validação: compara contagem de linhas origem vs destino.

Observações
- Pode ser filtrado para sincronizar apenas a mart (basta implementar whitelist/regex de tabelas).
- Pode ser tornado atômico (criar tabela temporária e renomear em transação).

---

### DAG existente: brasileirao_schema_sync
- Arquivo: `dags/brasileirao_sync_dag.py`
- Funções principais:
  - Detecta mudanças entre `dbt_dev_analytics`/`agregado` e `public`.
  - Sincroniza tabelas com logs de sucesso/erro.
  - Limpa logs antigos.

---

### Projeto dbt embarcado
- Base: `/usr/local/airflow/include/dbt`
- `profiles.yml` conectado ao Postgres do compose através de `host.docker.internal:5433`.
- `models/sources.yml` com `sources` para `dim`, `fato`, `agregado`.
- Ajustes de modelos para refletir colunas reais (ex.: `agregado.classificacao.time`).
- Modelo de teste materializado como tabela: `marts/core/teste_dbt_pipeline.sql`.

---

### Como rodar localmente
1) Subir Postgres/pgAdmin
```powershell
docker-compose -f .\docker-compose-postgres.yml up -d
```
2) Subir/atualizar Airflow
```powershell
cd .\brasileirao-airflow
astro dev start   # ou: astro dev restart
```
3) Executar DAGs
- Airflow UI: `http://localhost:8080`
- Rode `dbt_daily` e depois `sync_analytics_to_public`.
4) Validar no banco
```powershell
docker exec brasileirao-postgres psql -U brasileirao_user -d brasileirao_db -c "select table_schema, table_name from information_schema.tables where table_schema='public' order by 2;"
```

---

### Ajustar o escopo do dbt
- Airflow UI > Admin > Variables > `DBT_SELECTOR`:
  - `marts` (toda a mart com predecessores)
  - `path:models/intermediate`
  - `teste_dbt_pipeline`
  - Expressões avançadas: `state:modified+`, `+model_name`, `tag:minha_tag`.

---

### Credenciais pgAdmin / Postgres
- pgAdmin (web): `http://localhost:8081`
  - Email: `admin@brasileirao.com`
- Senha: `${PGADMIN_PASSWORD}`
- Conexão banco:
  - Via pgAdmin do container: Host `brasileirao-postgres`, Porta `5432`
  - Via ferramenta local: Host `localhost`, Porta `5433`
- DB: `${POSTGRES_DB}`, User: `${POSTGRES_USER}`, Password: `${POSTGRES_PASSWORD}`

---

### Troubleshooting
- dbt não encontrado: a task `dbt_build` cria venv e instala dbt por task.
- Erros de fonte/coluna: conferir `include/dbt/models/sources.yml` e nomes reais em tabelas (ex.: `agregado.classificacao.time`).
- Dependências entre modelos: usar `+path:models/marts` para incluir predecessores.

---

### Personalizações
- Sincronizar apenas mart: aplicar filtro de tabelas na `sincronizar_para_public`.
- Sync atômica: criar `public.{tabela}_tmp` e `ALTER TABLE ... RENAME` em transação.
- Mudar target do dbt: ajustar `DBT_TARGET` e `include/dbt/profiles.yml`.



