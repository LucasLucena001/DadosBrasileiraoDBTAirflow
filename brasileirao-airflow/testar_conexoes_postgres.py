#!/usr/bin/env python3
"""
Script para testar conexões PostgreSQL antes de usar com Astro
"""

import psycopg2
import sys
import time

def testar_conexao(host, port, database, user, password, nome):
    """Testa uma conexão específica do PostgreSQL"""
    print(f"🔍 Testando {nome}...")
    
    try:
        # Tentar conectar
        conn = psycopg2.connect(
            host=host,
            port=port,
            database=database,
            user=user,
            password=password,
            connect_timeout=5
        )
        
        cursor = conn.cursor()
        
        # Testar consulta básica
        cursor.execute("SELECT version();")
        versao = cursor.fetchone()[0]
        
        # Testar permissões (listar schemas)
        cursor.execute("SELECT schema_name FROM information_schema.schemata ORDER BY schema_name;")
        schemas = [row[0] for row in cursor.fetchall()]
        
        cursor.close()
        conn.close()
        
        print(f"   ✅ Conexão OK!")
        print(f"   📊 {versao[:60]}...")
        print(f"   🏛️ Schemas: {', '.join(schemas[:5])}{'...' if len(schemas) > 5 else ''}")
        
        return True, {
            'versao': versao,
            'schemas': schemas,
            'host': host,
            'port': port,
            'database': database
        }
        
    except psycopg2.OperationalError as e:
        print(f"   ❌ Erro de conexão: {e}")
        return False, str(e)
    except psycopg2.Error as e:
        print(f"   ❌ Erro PostgreSQL: {e}")
        return False, str(e)
    except Exception as e:
        print(f"   ❌ Erro geral: {e}")
        return False, str(e)

def verificar_portas_livres():
    """Verifica quais portas estão livres"""
    import socket
    
    print("🔍 === VERIFICANDO PORTAS DISPONÍVEIS ===\n")
    
    portas_teste = [5432, 5433, 5434, 5435]
    portas_livres = []
    
    for porta in portas_teste:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(1)
        
        resultado = sock.connect_ex(('localhost', porta))
        
        if resultado == 0:
            print(f"📊 Porta {porta}: 🔴 EM USO")
        else:
            print(f"📊 Porta {porta}: ✅ LIVRE")
            portas_livres.append(porta)
        
        sock.close()
    
    return portas_livres

def main():
    """Função principal"""
    print("🔍 === TESTE DE CONEXÕES POSTGRESQL ===\n")
    
    # Verificar portas
    portas_livres = verificar_portas_livres()
    
    print(f"\n📊 Portas livres para uso: {portas_livres}")
    
    # Testar conexões principais
    print(f"\n🔗 === TESTANDO CONEXÕES ===\n")
    
    resultados = {}
    
    # 1. PostgreSQL do Brasileirão (porta 5432)
    import os
    sucesso, info = testar_conexao(
        os.getenv('DB_HOST','localhost'), int(os.getenv('DB_PORT','5432')), os.getenv('DB_NAME','brasileirao'), os.getenv('DB_USER','admin'), os.getenv('DB_PASSWORD','change_me'),
        'PostgreSQL Brasileirão (via ENV)'
    )
    resultados['brasileirao'] = {'sucesso': sucesso, 'info': info}
    
    print()
    
    # 2. Testar se há PostgreSQL na porta 5434 (caso use configuração alternativa)
    if 5434 in portas_livres:
        print("📊 Porta 5434 livre - boa para PostgreSQL do Astro")
    else:
        sucesso, info = testar_conexao(
            'localhost', 5434, 'airflow', 'airflow', 'airflow',
            'PostgreSQL Astro (5434)'
        )
        resultados['astro'] = {'sucesso': sucesso, 'info': info}
    
    print()
    
    # 3. Verificar se schemas necessários existem no Brasileirão
    if resultados['brasileirao']['sucesso']:
        print("🔍 === VERIFICANDO SCHEMAS DO BRASILEIRÃO ===\n")
        
        schemas_info = resultados['brasileirao']['info']['schemas']
        schemas_necessarios = ['dbt_dev_analytics', 'agregado', 'public']
        
        for schema in schemas_necessarios:
            if schema in schemas_info:
                print(f"   ✅ Schema '{schema}' encontrado")
            else:
                print(f"   ❌ Schema '{schema}' NÃO encontrado")
    
    # Gerar recomendações
    print(f"\n🎯 === RECOMENDAÇÕES ===\n")
    
    if resultados['brasileirao']['sucesso']:
        print("✅ OPÇÃO 1 - USAR POSTGRESQL EXTERNO (RECOMENDADA):")
        print("   • Use o arquivo: docker-compose.override.yml")
        print("   • Astro usará seu PostgreSQL existente na porta 5432")
        print("   • Metadados do Airflow ficarão no mesmo banco")
        print("   • Comando: astro dev start")
        
        if 5434 in portas_livres:
            print("\n✅ OPÇÃO 2 - POSTGRESQL SEPARADO:")
            print("   • Renomeie: docker-compose.override-alternativa.yml")
            print("   • Para: docker-compose.override.yml")
            print("   • Astro terá PostgreSQL próprio na porta 5434")
            print("   • Dados do Brasileirão na porta 5432 (inalterados)")
    else:
        print("❌ PROBLEMA DETECTADO:")
        print("   • PostgreSQL do Brasileirão não está acessível")
        print("   • Verifique se o serviço está rodando")
        print("   • Verifique credenciais (DB_USER/DB_PASSWORD)")
        print("   • Verifique se porta 5432 está correta")
    
    print(f"\n🚀 === PRÓXIMOS PASSOS ===")
    print("1. Escolha uma das configurações acima")
    print("2. Execute: astro dev init brasileirao-airflow")
    print("3. Copie a DAG: dags/brasileirao_sync_dag.py")
    print("4. Execute: astro dev start")
    print("5. Acesse: http://localhost:8080")

if __name__ == "__main__":
    main()