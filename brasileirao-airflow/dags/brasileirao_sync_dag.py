from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.operators.postgres import PostgresOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook
from airflow.models import Variable
from datetime import datetime, timedelta
import pandas as pd
import logging

# =============================================================================
# CONFIGURAÇÕES DA DAG
# =============================================================================
default_args = {
    'owner': 'brasileirao-team',
    'depends_on_past': False,
    'start_date': datetime(2025, 1, 5),
    'email_on_failure': False,
    'email_on_retry': False,
    'retries': 2,
    'retry_delay': timedelta(minutes=5),
}

dag = DAG(
    'brasileirao_schema_sync',
    default_args=default_args,
    description='Sincronização automática de schemas dbt_dev_analytics e agregado para public',
    schedule=timedelta(minutes=30),  # A cada 30 minutos
    catchup=False,
    max_active_runs=1,
    tags=['brasileirao', 'sync', 'database']
)

# =============================================================================
# CONFIGURAÇÕES DE CONEXÃO
# =============================================================================
POSTGRES_CONN_ID = 'postgres_brasileirao'
SCHEMAS_ORIGEM = ['dbt_dev_analytics', 'agregado']
SCHEMA_DESTINO = 'public'

# =============================================================================
# FUNÇÕES DE NEGÓCIO
# =============================================================================
def detectar_mudancas_schemas(**context):
    """Detecta mudanças nos schemas monitorados"""
    hook = PostgresHook(postgres_conn_id=POSTGRES_CONN_ID)
    
    mudancas_detectadas = []
    
    for schema in SCHEMAS_ORIGEM:
        logging.info(f"🔍 Verificando schema {schema}...")
        
        # Obter tabelas atuais do schema
        sql_tabelas = f"""
            SELECT table_name, 
                   pg_total_relation_size(table_schema||'.'||table_name) as size_bytes
            FROM information_schema.tables 
            WHERE table_schema = '{schema}'
            AND table_type = 'BASE TABLE'
            ORDER BY table_name
        """
        
        tabelas_origem = hook.get_records(sql_tabelas)
        
        for nome_tabela, tamanho in tabelas_origem:
            # Verificar se existe no public
            sql_check_public = f"""
                SELECT COUNT(*), 
                       COALESCE(pg_total_relation_size('public.{nome_tabela}'), 0) as size_public
                FROM information_schema.tables 
                WHERE table_schema = 'public' 
                AND table_name = '{nome_tabela}'
            """
            
            resultado_public = hook.get_first(sql_check_public)
            existe_public = resultado_public[0] > 0
            tamanho_public = resultado_public[1]
            
            # Contar registros no schema origem
            count_origem = hook.get_first(f"SELECT COUNT(*) FROM {schema}.{nome_tabela}")[0]
            
            if not existe_public:
                # Nova tabela
                mudancas_detectadas.append({
                    'tipo': 'nova',
                    'schema': schema,
                    'tabela': nome_tabela,
                    'registros': count_origem,
                    'motivo': 'Tabela não existe no public'
                })
                logging.info(f"📊 Nova tabela: {schema}.{nome_tabela}")
                
            elif tamanho != tamanho_public:
                # Tabela modificada
                count_public = hook.get_first(f"SELECT COUNT(*) FROM public.{nome_tabela}")[0]
                
                mudancas_detectadas.append({
                    'tipo': 'modificada',
                    'schema': schema,
                    'tabela': nome_tabela,
                    'registros_origem': count_origem,
                    'registros_public': count_public,
                    'motivo': f'Tamanho diferente: {tamanho} vs {tamanho_public}'
                })
                logging.info(f"🔄 Tabela modificada: {schema}.{nome_tabela}")
    
    # Armazenar mudanças para próxima task
    context['task_instance'].xcom_push(key='mudancas', value=mudancas_detectadas)
    
    if mudancas_detectadas:
        logging.info(f"📊 Total de mudanças detectadas: {len(mudancas_detectadas)}")
        return f"mudancas_detectadas.{len(mudancas_detectadas)}"
    else:
        logging.info("✅ Nenhuma mudança detectada")
        return "sem_mudancas"

def sincronizar_tabela_especifica(schema_origem, nome_tabela, **context):
    """Sincroniza uma tabela específica para o schema public"""
    hook = PostgresHook(postgres_conn_id=POSTGRES_CONN_ID)
    
    try:
        logging.info(f"🔄 Sincronizando {schema_origem}.{nome_tabela}")
        
        # Verificar se tabela existe no origem
        check_sql = f"""
            SELECT COUNT(*) 
            FROM information_schema.tables 
            WHERE table_schema = '{schema_origem}' 
            AND table_name = '{nome_tabela}'
        """
        
        if not hook.get_first(check_sql)[0]:
            raise Exception(f"Tabela {schema_origem}.{nome_tabela} não encontrada")
        
        # Dropar tabela no public se existir
        hook.run(f"DROP TABLE IF EXISTS public.{nome_tabela}")
        
        # Criar tabela no public como cópia
        sync_sql = f"""
            CREATE TABLE public.{nome_tabela} AS 
            SELECT * FROM {schema_origem}.{nome_tabela}
        """
        hook.run(sync_sql)
        
        # Verificar sucesso
        count_result = hook.get_first(f"SELECT COUNT(*) FROM public.{nome_tabela}")
        registros = count_result[0]
        
        # Log de sucesso
        log_sql = f"""
            INSERT INTO public.sync_log (
                timestamp_sync, schema_origem, table_name, action, status, 
                message, registros_sincronizados
            ) VALUES (
                NOW(), '{schema_origem}', '{nome_tabela}', 'airflow_sync', 'success',
                'Sincronização via Airflow', {registros}
            )
        """
        hook.run(log_sql)
        
        logging.info(f"✅ {nome_tabela} sincronizada: {registros:,} registros")
        return {'status': 'success', 'registros': registros}
        
    except Exception as e:
        error_msg = str(e)
        logging.error(f"❌ Erro ao sincronizar {nome_tabela}: {error_msg}")
        
        # Log de erro
        log_sql = f"""
            INSERT INTO public.sync_log (
                timestamp_sync, schema_origem, table_name, action, status, message
            ) VALUES (
                NOW(), '{schema_origem}', '{nome_tabela}', 'airflow_sync', 'error',
                '{error_msg}'
            )
        """
        hook.run(log_sql)
        
        raise

def processar_sincronizacoes(**context):
    """Processa todas as sincronizações necessárias"""
    mudancas = context['task_instance'].xcom_pull(key='mudancas')
    
    if not mudancas:
        logging.info("✅ Nenhuma sincronização necessária")
        return
    
    resultados = []
    
    for mudanca in mudancas:
        try:
            resultado = sincronizar_tabela_especifica(
                mudanca['schema'], 
                mudanca['tabela'],
                **context
            )
            resultados.append({
                'tabela': f"{mudanca['schema']}.{mudanca['tabela']}",
                'status': 'success',
                'registros': resultado['registros']
            })
        except Exception as e:
            resultados.append({
                'tabela': f"{mudanca['schema']}.{mudanca['tabela']}",
                'status': 'error',
                'erro': str(e)
            })
    
    # Resumo final
    sucessos = len([r for r in resultados if r['status'] == 'success'])
    erros = len([r for r in resultados if r['status'] == 'error'])
    
    logging.info(f"📊 Resumo da sincronização:")
    logging.info(f"   ✅ Sucessos: {sucessos}")
    logging.info(f"   ❌ Erros: {erros}")
    
    return resultados

def validar_sincronizacao(**context):
    """Valida se a sincronização foi bem-sucedida"""
    hook = PostgresHook(postgres_conn_id=POSTGRES_CONN_ID)
    
    problemas = []
    
    for schema in SCHEMAS_ORIGEM:
        # Obter tabelas do schema origem
        sql_origem = f"""
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = '{schema}'
            AND table_type = 'BASE TABLE'
        """
        
        tabelas_origem = [row[0] for row in hook.get_records(sql_origem)]
        
        for tabela in tabelas_origem:
            # Verificar se existe no public
            sql_check = f"""
                SELECT COUNT(*) 
                FROM information_schema.tables 
                WHERE table_schema = 'public' 
                AND table_name = '{tabela}'
            """
            
            existe_public = hook.get_first(sql_check)[0] > 0
            
            if not existe_public:
                problemas.append(f"Tabela {schema}.{tabela} não foi sincronizada")
            else:
                # Comparar contagens
                count_origem = hook.get_first(f"SELECT COUNT(*) FROM {schema}.{tabela}")[0]
                count_public = hook.get_first(f"SELECT COUNT(*) FROM public.{tabela}")[0]
                
                if count_origem != count_public:
                    problemas.append(f"Tabela {tabela}: {count_origem} origem vs {count_public} public")
    
    if problemas:
        error_msg = "Problemas na validação: " + "; ".join(problemas)
        logging.error(error_msg)
        raise Exception(error_msg)
    else:
        logging.info("✅ Validação bem-sucedida - todos os schemas sincronizados")

# =============================================================================
# DEFINIÇÃO DAS TASKS
# =============================================================================

# Task 1: Detectar mudanças
task_detectar = PythonOperator(
    task_id='detectar_mudancas',
    python_callable=detectar_mudancas_schemas,
    dag=dag,
)

# Task 2: Processar sincronizações
task_sincronizar = PythonOperator(
    task_id='processar_sincronizacoes',
    python_callable=processar_sincronizacoes,
    dag=dag,
)

# Task 3: Validar resultado
task_validar = PythonOperator(
    task_id='validar_sincronizacao',
    python_callable=validar_sincronizacao,
    dag=dag,
)

# Task 4: Limpeza e manutenção (opcional)
task_limpeza = PostgresOperator(
    task_id='limpeza_logs_antigos',
    postgres_conn_id=POSTGRES_CONN_ID,
    sql="""
        DELETE FROM public.sync_log 
        WHERE timestamp_sync < NOW() - INTERVAL '7 days';
    """,
    dag=dag,
)

# =============================================================================
# DEPENDÊNCIAS DAS TASKS
# =============================================================================
task_detectar >> task_sincronizar >> task_validar >> task_limpeza