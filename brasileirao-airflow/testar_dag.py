#!/usr/bin/env python3
"""
Script para testar se a DAG carrega sem erros
"""
import sys
import os
sys.path.append('/usr/local/airflow/dags')

try:
    print("🔍 Testando importação da DAG...")
    from brasileirao_sync_dag import dag
    
    print("✅ DAG importada com sucesso!")
    print(f"📊 Nome da DAG: {dag.dag_id}")
    print(f"📅 Schedule: {dag.schedule_interval}")
    print(f"🏷️  Tags: {dag.tags}")
    print(f"📝 Descrição: {dag.description}")
    
    print(f"\n🔧 Tasks na DAG:")
    for task in dag.tasks:
        print(f"   • {task.task_id} ({type(task).__name__})")
    
    print(f"\n✅ Total de {len(dag.tasks)} tasks carregadas com sucesso!")
    
except Exception as e:
    print(f"❌ ERRO ao importar DAG: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)