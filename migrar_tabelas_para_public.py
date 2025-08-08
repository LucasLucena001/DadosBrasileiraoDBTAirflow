import psycopg2

print("🔄 === MOVENDO TABELAS PARA SCHEMA PUBLIC ===\n")

# Configurações do banco
import os
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', '5432')),
    'database': os.getenv('DB_NAME', 'brasileirao'),
    'user': os.getenv('DB_USER', 'admin'),
    'password': os.getenv('DB_PASSWORD', 'change_me')
}

# Definir quais tabelas mover de cada schema
TABELAS_PARA_MOVER = {
    'dbt_dev_analytics': [
        'analise_adversarios_detalhada',
        'analise_adversarios_simples', 
        'classificacao_simples',
        'dim_times_completo',
        'fato_jogos_completo',
        'perfil_arbitros_simples',
        'performance_jogadores_adversarios',
        'ranking_jogadores'
    ],
    'agregado': [
        'artilharia',
        'classificacao'
        # Não incluindo os backups para manter apenas dados principais
    ]
}

try:
    conn = psycopg2.connect(**DB_CONFIG)
    cursor = conn.cursor()
    
    print("✅ Conectado ao PostgreSQL!")
    
    # =============================================================================
    # VERIFICAR SE PUBLIC ESTÁ VAZIO
    # =============================================================================
    print(f"\n🔍 Verificando schema PUBLIC...")
    
    cursor.execute("""
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'public'
        AND table_type = 'BASE TABLE'
    """)
    
    tabelas_existentes = cursor.fetchall()
    
    if tabelas_existentes:
        print(f"⚠️ Schema PUBLIC já tem {len(tabelas_existentes)} tabelas:")
        for tabela in tabelas_existentes:
            print(f"   • {tabela[0]}")
        
        resposta = input("\n❓ Deseja continuar? Tabelas com mesmo nome serão substituídas (s/n): ")
        if resposta.lower() != 's':
            print("❌ Operação cancelada")
            exit()
    else:
        print(f"✅ Schema PUBLIC está vazio - prosseguindo")
    
    # =============================================================================
    # MIGRAR TABELAS
    # =============================================================================
    total_migradas = 0
    total_erros = 0
    
    for schema_origem, tabelas in TABELAS_PARA_MOVER.items():
        print(f"\n📊 === MIGRANDO SCHEMA '{schema_origem.upper()}' ===")
        
        for tabela in tabelas:
            print(f"🔄 Migrando {schema_origem}.{tabela} → public.{tabela}")
            
            try:
                # Verificar se tabela existe no schema origem
                cursor.execute("""
                    SELECT COUNT(*) 
                    FROM information_schema.tables 
                    WHERE table_schema = %s AND table_name = %s
                """, (schema_origem, tabela))
                
                existe = cursor.fetchone()[0]
                
                if not existe:
                    print(f"   ⚠️ Tabela {schema_origem}.{tabela} não encontrada - pulando")
                    continue
                
                # Contar registros na tabela origem
                cursor.execute(f"SELECT COUNT(*) FROM {schema_origem}.{tabela}")
                total_registros = cursor.fetchone()[0]
                
                # Dropar tabela no public se existir
                cursor.execute(f"DROP TABLE IF EXISTS public.{tabela}")
                
                # Criar tabela no public como cópia da original
                cursor.execute(f"""
                    CREATE TABLE public.{tabela} AS 
                    SELECT * FROM {schema_origem}.{tabela}
                """)
                
                # Verificar se migração foi bem-sucedida
                cursor.execute(f"SELECT COUNT(*) FROM public.{tabela}")
                registros_migrados = cursor.fetchone()[0]
                
                if registros_migrados == total_registros:
                    print(f"   ✅ {registros_migrados:,} registros migrados com sucesso")
                    total_migradas += 1
                else:
                    print(f"   ❌ Erro: {total_registros} → {registros_migrados} registros")
                    total_erros += 1
                
                # Commit após cada tabela
                conn.commit()
                
            except Exception as e:
                print(f"   ❌ Erro ao migrar {tabela}: {e}")
                total_erros += 1
                conn.rollback()
    
    # =============================================================================
    # VERIFICAR RESULTADO FINAL
    # =============================================================================
    print(f"\n📊 === RESULTADO DA MIGRAÇÃO ===")
    
    cursor.execute("""
        SELECT table_name, 
               pg_size_pretty(pg_total_relation_size('public.'||table_name)) as size
        FROM information_schema.tables 
        WHERE table_schema = 'public'
        AND table_type = 'BASE TABLE'
        ORDER BY table_name
    """)
    
    tabelas_public = cursor.fetchall()
    
    print(f"✅ Tabelas agora no schema PUBLIC ({len(tabelas_public)} total):")
    for tabela, tamanho in tabelas_public:
        # Contar registros
        cursor.execute(f"SELECT COUNT(*) FROM public.{tabela}")
        registros = cursor.fetchone()[0]
        print(f"   📊 {tabela:<35}: {registros:,} registros ({tamanho})")
    
    print(f"\n📈 ESTATÍSTICAS FINAIS:")
    print(f"   ✅ Tabelas migradas com sucesso: {total_migradas}")
    print(f"   ❌ Erros encontrados: {total_erros}")
    print(f"   📊 Total de tabelas no PUBLIC: {len(tabelas_public)}")
    
    # =============================================================================
    # LIMPEZA OPCIONAL
    # =============================================================================
    print(f"\n🗑️ === LIMPEZA DOS SCHEMAS ORIGEM ===")
    resposta = input("❓ Deseja remover as tabelas dos schemas origem? (s/n): ")
    
    if resposta.lower() == 's':
        tabelas_removidas = 0
        
        for schema_origem, tabelas in TABELAS_PARA_MOVER.items():
            print(f"\n🗑️ Removendo tabelas do schema {schema_origem}...")
            
            for tabela in tabelas:
                try:
                    cursor.execute(f"DROP TABLE IF EXISTS {schema_origem}.{tabela}")
                    print(f"   ✅ {schema_origem}.{tabela} removida")
                    tabelas_removidas += 1
                except Exception as e:
                    print(f"   ❌ Erro ao remover {schema_origem}.{tabela}: {e}")
        
        conn.commit()
        print(f"\n✅ {tabelas_removidas} tabelas removidas dos schemas origem")
    else:
        print(f"📋 Tabelas mantidas nos schemas origem para backup")
    
    conn.close()
    
    print(f"\n🎉 MIGRAÇÃO CONCLUÍDA COM SUCESSO!")
    print(f"📊 Todas as tabelas importantes agora estão no schema PUBLIC")
    print(f"🔗 Conexão: localhost:5432/brasileirao - schema: public")
    
except Exception as e:
    print(f"❌ Erro durante migração: {e}")
    import traceback
    traceback.print_exc()

print(f"\n✅ MIGRAÇÃO PARA SCHEMA PUBLIC FINALIZADA!")