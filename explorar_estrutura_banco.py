import os
import psycopg2
from psycopg2.extras import RealDictCursor

print("🔍 === EXPLORAÇÃO COMPLETA DA ESTRUTURA DO BANCO ===\n")

# Configurações de conexão
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', '5432')),
    'database': os.getenv('DB_NAME', 'brasileirao'),
    'user': os.getenv('DB_USER', 'admin'),
    'password': os.getenv('DB_PASSWORD', 'change_me')
}

def explorar_banco():
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        cursor = conn.cursor(cursor_factory=RealDictCursor)
        
        print("✅ Conexão estabelecida!\n")
        
        # 1. LISTAR TODOS OS SCHEMAS
        print("📁 === SCHEMAS DISPONÍVEIS ===")
        cursor.execute("""
            SELECT schema_name 
            FROM information_schema.schemata 
            WHERE schema_name NOT IN ('information_schema', 'pg_catalog', 'pg_toast')
            ORDER BY schema_name;
        """)
        schemas = cursor.fetchall()
        print(f"   Total de schemas: {len(schemas)}")
        for schema in schemas:
            print(f"   📁 {schema['schema_name']}")
        
        # 2. PARA CADA SCHEMA, LISTAR TABELAS E COLUNAS
        for schema in schemas:
            schema_name = schema['schema_name']
            print(f"\n🗂️  === SCHEMA: {schema_name.upper()} ===")
            
            # Listar tabelas do schema
            cursor.execute("""
                SELECT table_name 
                FROM information_schema.tables 
                WHERE table_schema = %s AND table_type = 'BASE TABLE'
                ORDER BY table_name;
            """, (schema_name,))
            
            tabelas = cursor.fetchall()
            print(f"   📊 Total de tabelas: {len(tabelas)}")
            
            for tabela in tabelas:
                table_name = tabela['table_name']
                print(f"\n   📋 TABELA: {schema_name}.{table_name}")
                
                # Informações das colunas
                cursor.execute("""
                    SELECT 
                        column_name,
                        data_type,
                        is_nullable,
                        column_default,
                        character_maximum_length
                    FROM information_schema.columns 
                    WHERE table_schema = %s AND table_name = %s
                    ORDER BY ordinal_position;
                """, (schema_name, table_name))
                
                colunas = cursor.fetchall()
                
                # Contar registros na tabela
                try:
                    cursor.execute(f"SELECT COUNT(*) as total FROM {schema_name}.{table_name}")
                    total_registros = cursor.fetchone()['total']
                except:
                    total_registros = "N/A"
                
                print(f"      📈 Total de registros: {total_registros}")
                print(f"      📝 Colunas ({len(colunas)}):")
                print("         NOME                    | TIPO              | NULL? | PADRÃO")
                print("         " + "-" * 70)
                
                for coluna in colunas:
                    nome = coluna['column_name']
                    tipo = coluna['data_type']
                    if coluna['character_maximum_length']:
                        tipo += f"({coluna['character_maximum_length']})"
                    nullable = "SIM" if coluna['is_nullable'] == 'YES' else "NÃO"
                    default = coluna['column_default'] or ""
                    if len(default) > 15:
                        default = default[:12] + "..."
                    
                    print(f"         {nome:<23} | {tipo:<17} | {nullable:<5} | {default}")
                
                # Mostrar algumas amostras de dados (primeiras 3 linhas)
                try:
                    cursor.execute(f"SELECT * FROM {schema_name}.{table_name} LIMIT 3")
                    amostras = cursor.fetchall()
                    
                    if amostras:
                        print(f"\n      🔍 AMOSTRA DE DADOS (3 primeiras linhas):")
                        for i, amostra in enumerate(amostras, 1):
                            print(f"         Linha {i}:")
                            for coluna_nome, valor in amostra.items():
                                valor_str = str(valor)
                                if len(valor_str) > 50:
                                    valor_str = valor_str[:47] + "..."
                                print(f"           {coluna_nome}: {valor_str}")
                            print()
                except Exception as e:
                    print(f"      ⚠️ Erro ao buscar amostras: {e}")
        
        # 3. CHAVES PRIMÁRIAS
        print(f"\n🔑 === CHAVES PRIMÁRIAS ===")
        cursor.execute("""
            SELECT 
                tc.table_schema,
                tc.table_name,
                kcu.column_name,
                tc.constraint_name
            FROM information_schema.table_constraints tc
            JOIN information_schema.key_column_usage kcu 
                ON tc.constraint_name = kcu.constraint_name
                AND tc.table_schema = kcu.table_schema
            WHERE tc.constraint_type = 'PRIMARY KEY'
                AND tc.table_schema NOT IN ('information_schema', 'pg_catalog')
            ORDER BY tc.table_schema, tc.table_name;
        """)
        
        pks = cursor.fetchall()
        for pk in pks:
            print(f"   🔑 {pk['table_schema']}.{pk['table_name']} -> {pk['column_name']}")
        
        # 4. CHAVES ESTRANGEIRAS
        print(f"\n🔗 === CHAVES ESTRANGEIRAS ===")
        cursor.execute("""
            SELECT
                tc.table_schema,
                tc.table_name,
                kcu.column_name,
                ccu.table_schema AS foreign_table_schema,
                ccu.table_name AS foreign_table_name,
                ccu.column_name AS foreign_column_name
            FROM information_schema.table_constraints AS tc
            JOIN information_schema.key_column_usage AS kcu
                ON tc.constraint_name = kcu.constraint_name
                AND tc.table_schema = kcu.table_schema
            JOIN information_schema.constraint_column_usage AS ccu
                ON ccu.constraint_name = tc.constraint_name
                AND ccu.table_schema = tc.table_schema
            WHERE tc.constraint_type = 'FOREIGN KEY'
                AND tc.table_schema NOT IN ('information_schema', 'pg_catalog')
            ORDER BY tc.table_schema, tc.table_name;
        """)
        
        fks = cursor.fetchall()
        for fk in fks:
            print(f"   🔗 {fk['table_schema']}.{fk['table_name']}.{fk['column_name']} -> "
                  f"{fk['foreign_table_schema']}.{fk['foreign_table_name']}.{fk['foreign_column_name']}")
        
        # 5. ÍNDICES
        print(f"\n📇 === ÍNDICES ===")
        cursor.execute("""
            SELECT 
                schemaname,
                tablename,
                indexname,
                indexdef
            FROM pg_indexes
            WHERE schemaname NOT IN ('information_schema', 'pg_catalog')
            ORDER BY schemaname, tablename, indexname;
        """)
        
        indices = cursor.fetchall()
        schema_atual = ""
        for indice in indices:
            if indice['schemaname'] != schema_atual:
                schema_atual = indice['schemaname']
                print(f"\n   📁 Schema: {schema_atual}")
            print(f"      📇 {indice['tablename']}.{indice['indexname']}")
        
        # 6. RESUMO ESTATÍSTICO
        print(f"\n📊 === RESUMO ESTATÍSTICO ===")
        
        # Total de tabelas por schema
        cursor.execute("""
            SELECT 
                table_schema,
                COUNT(*) as total_tabelas
            FROM information_schema.tables 
            WHERE table_schema NOT IN ('information_schema', 'pg_catalog', 'pg_toast')
                AND table_type = 'BASE TABLE'
            GROUP BY table_schema
            ORDER BY table_schema;
        """)
        
        resumo_tabelas = cursor.fetchall()
        print("   📋 Tabelas por schema:")
        for resumo in resumo_tabelas:
            print(f"      {resumo['table_schema']}: {resumo['total_tabelas']} tabelas")
        
        # Total de colunas por schema
        cursor.execute("""
            SELECT 
                table_schema,
                COUNT(*) as total_colunas
            FROM information_schema.columns 
            WHERE table_schema NOT IN ('information_schema', 'pg_catalog', 'pg_toast')
            GROUP BY table_schema
            ORDER BY table_schema;
        """)
        
        resumo_colunas = cursor.fetchall()
        print("\n   📝 Colunas por schema:")
        for resumo in resumo_colunas:
            print(f"      {resumo['table_schema']}: {resumo['total_colunas']} colunas")
        
        # 7. TIPOS DE DADOS MAIS USADOS
        print(f"\n📊 === TIPOS DE DADOS MAIS USADOS ===")
        cursor.execute("""
            SELECT 
                data_type,
                COUNT(*) as quantidade
            FROM information_schema.columns 
            WHERE table_schema NOT IN ('information_schema', 'pg_catalog', 'pg_toast')
            GROUP BY data_type
            ORDER BY quantidade DESC;
        """)
        
        tipos_dados = cursor.fetchall()
        for tipo in tipos_dados:
            print(f"      {tipo['data_type']}: {tipo['quantidade']} colunas")
        
        conn.close()
        
        print(f"\n🎯 === EXPLORAÇÃO CONCLUÍDA ===")
        print("✅ Estrutura completa do banco mapeada!")
        print("✅ Todas as tabelas, colunas e relacionamentos identificados!")
        print("✅ Dados prontos para criação de consultas otimizadas!")
        
    except Exception as e:
        print(f"❌ Erro na exploração: {e}")

# Executar exploração
if __name__ == "__main__":
    explorar_banco()