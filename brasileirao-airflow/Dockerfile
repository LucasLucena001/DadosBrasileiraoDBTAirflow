FROM astrocrpublic.azurecr.io/runtime:3.0-6

# Set DBT project paths
ENV DBT_PROJECT_DIR=/usr/local/airflow/include/dbt \
    DBT_PROFILES_DIR=/usr/local/airflow/include/dbt

# Copy dbt project into image (for CI builds). At runtime, the host volume will also mount it.
COPY include/dbt ${DBT_PROJECT_DIR}

# Install Python dependencies (dbt, etc.)
COPY requirements.txt /usr/local/airflow/requirements.txt
RUN pip install --no-cache-dir -r /usr/local/airflow/requirements.txt
