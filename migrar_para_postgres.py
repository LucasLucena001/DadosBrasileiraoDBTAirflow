import pandas as pd
import psycopg2
from sqlalchemy import create_engine
import os
from datetime import datetime

print("🚀 === MIGRAÇÃO BRASILEIRÃO PARA POSTGRESQL ===\n")

# =============================================================================
# CONFIGURAÇÕES DE CONEXÃO
# =============================================================================
import os
DB_CONFIG = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': int(os.getenv('DB_PORT', '5432')),
    'database': os.getenv('DB_NAME', 'brasileirao'),
    'user': os.getenv('DB_USER', 'admin'),
    'password': os.getenv('DB_PASSWORD', 'change_me')
}

# =============================================================================
# TABELAS PARA MIGRAR (na ordem correta)
# =============================================================================
TABELAS_MIGRACAO = [
    # DIMENSÕES (primeiro - são referências)
    {"arquivo": "dim_arbitros.xlsx", "schema": "dim", "tabela": "arbitros"},
    {"arquivo": "dim_estadios.xlsx", "schema": "dim", "tabela": "estadios"},
    {"arquivo": "dim_eventos.xlsx", "schema": "dim", "tabela": "eventos"},
    {"arquivo": "dim_jogadores.xlsx", "schema": "dim", "tabela": "jogadores"},
    {"arquivo": "dim_posicao.xlsx", "schema": "dim", "tabela": "posicao"},
    {"arquivo": "dim_rodada.xlsx", "schema": "dim", "tabela": "rodada"},
    {"arquivo": "dim_tecnicos.xlsx", "schema": "dim", "tabela": "tecnicos"},
    {"arquivo": "dim_time.xlsx", "schema": "dim", "tabela": "time"},
    
    # FATOS (segundo - dependem das dimensões)
    {"arquivo": "fato_jogos.xlsx", "schema": "fato", "tabela": "jogos"},
    {"arquivo": "fato_escalacao.xlsx", "schema": "fato", "tabela": "escalacao"},
    {"arquivo": "fato_eventos_jogo.xlsx", "schema": "fato", "tabela": "eventos_jogo"},
    {"arquivo": "fato_arbitragem.xlsx", "schema": "fato", "tabela": "arbitragem"},
    {"arquivo": "fato_estatisticas_jogador.xlsx", "schema": "fato", "tabela": "estatisticas_jogador"},
    
    # AGREGADAS (terceiro - podem ser recalculadas)
    {"arquivo": "tabela_artilharia.xlsx", "schema": "agregado", "tabela": "artilharia"},
    {"arquivo": "backup_tabela_classificacao_pre_correcao.xlsx", "schema": "agregado", "tabela": "classificacao"},
]

# =============================================================================
# FUNÇÕES AUXILIARES
# =============================================================================
def testar_conexao():
    """Testa conexão com PostgreSQL"""
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        conn.close()
        return True
    except Exception as e:
        print(f"❌ Erro de conexão: {e}")
        return False

def criar_engine():
    """Cria engine SQLAlchemy"""
    conn_string = f"postgresql://{DB_CONFIG['user']}:{DB_CONFIG['password']}@{DB_CONFIG['host']}:{DB_CONFIG['port']}/{DB_CONFIG['database']}"
    return create_engine(conn_string)

def limpar_nomes_colunas(df):
    """Limpa nomes de colunas para PostgreSQL"""
    # Converter para lowercase e substituir espaços
    df.columns = [col.lower().replace(' ', '_').replace('-', '_') for col in df.columns]
    return df

# =============================================================================
# MIGRAÇÃO PRINCIPAL
# =============================================================================
def migrar_dados():
    print("🔌 Testando conexão com PostgreSQL...")
    
    if not testar_conexao():
        print("❌ Falha na conexão! Verifique se o container está rodando.")
        print("💡 Execute: docker run --name brasileirao-db -e POSTGRES_DB=$POSTGRES_DB -e POSTGRES_USER=$POSTGRES_USER -e POSTGRES_PASSWORD=$POSTGRES_PASSWORD -p 5432:5432 -v $(pwd)/postgres-data:/var/lib/postgresql/data -d postgres:16")
        return False
    
    print("✅ Conexão estabelecida!")
    
    # Criar schemas se não existirem
    print("🏛️ Criando schemas...")
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        cursor = conn.cursor()
        
        # Criar schemas
        cursor.execute("CREATE SCHEMA IF NOT EXISTS dim;")
        cursor.execute("CREATE SCHEMA IF NOT EXISTS fato;")
        cursor.execute("CREATE SCHEMA IF NOT EXISTS agregado;")
        
        # Adicionar comentários
        cursor.execute("COMMENT ON SCHEMA dim IS 'Tabelas dimensão do Brasileirão Série A';")
        cursor.execute("COMMENT ON SCHEMA fato IS 'Tabelas fato com transações e eventos';")
        cursor.execute("COMMENT ON SCHEMA agregado IS 'Tabelas agregadas e relatórios';")
        
        conn.commit()
        conn.close()
        print("✅ Schemas criados com sucesso!")
    except Exception as e:
        print(f"⚠️ Erro ao criar schemas: {e}")
    
    print()
    
    # Criar engine
    engine = criar_engine()
    
    total_tabelas = len(TABELAS_MIGRACAO)
    tabelas_migradas = 0
    erros = []
    
    print(f"📊 Iniciando migração de {total_tabelas} tabelas...\n")
    
    for i, tabela_info in enumerate(TABELAS_MIGRACAO, 1):
        arquivo = tabela_info["arquivo"]
        schema = tabela_info["schema"]
        tabela = tabela_info["tabela"]
        tabela_completa = f"{schema}.{tabela}"
        
        print(f"[{i:2d}/{total_tabelas}] 📁 {arquivo} → {tabela_completa}")
        
        try:
            # Verificar se arquivo existe
            caminho_arquivo = os.path.join("dados", arquivo)
            if not os.path.exists(caminho_arquivo):
                raise FileNotFoundError(f"Arquivo não encontrado: {caminho_arquivo}")
            
            # Carregar dados do Excel
            df = pd.read_excel(caminho_arquivo)
            
            # Limpar nomes das colunas
            df = limpar_nomes_colunas(df)
            
            # Migrar para PostgreSQL
            df.to_sql(
                name=tabela,
                con=engine,
                schema=schema,
                if_exists='replace',  # Substitui se já existir
                index=False,
                method='multi'  # Inserção em lote para performance
            )
            
            registros = len(df)
            colunas = len(df.columns)
            print(f"     ✅ {registros:,} registros, {colunas} colunas")
            
            tabelas_migradas += 1
            
        except Exception as e:
            erro_msg = f"Erro em {arquivo}: {str(e)}"
            erros.append(erro_msg)
            print(f"     ❌ {erro_msg}")
    
    # Fechar engine
    engine.dispose()
    
    # Relatório final
    print(f"\n📊 === RELATÓRIO DE MIGRAÇÃO ===")
    print(f"✅ Tabelas migradas: {tabelas_migradas}/{total_tabelas}")
    print(f"❌ Erros encontrados: {len(erros)}")
    
    if erros:
        print(f"\n🔍 DETALHES DOS ERROS:")
        for erro in erros:
            print(f"   ❌ {erro}")
    
    if tabelas_migradas == total_tabelas:
        print(f"\n🎉 MIGRAÇÃO 100% CONCLUÍDA!")
        print(f"🏆 Banco PostgreSQL do Brasileirão pronto para uso!")
        
        # Mostrar informações de conexão
        print(f"\n📊 INFORMAÇÕES DE CONEXÃO:")
        print(f"   Host: {DB_CONFIG['host']}")
        print(f"   Porta: {DB_CONFIG['port']}")
        print(f"   Database: {DB_CONFIG['database']}")
        print(f"   Usuário: {DB_CONFIG['user']}")
        print(f"   Senha: {DB_CONFIG['password']}")
        
        print(f"\n🌐 PGADMIN (se instalado):")
        print(f"   Conecte usando as credenciais acima")
        print(f"   ou use seu cliente SQL preferido")
        
        return True
    else:
        print(f"\n⚠️ Migração incompleta - {len(erros)} erro(s) encontrado(s)")
        return False

# =============================================================================
# VERIFICAÇÃO DE DEPENDÊNCIAS
# =============================================================================
def verificar_dependencias():
    """Verifica se as dependências estão instaladas"""
    try:
        import psycopg2
        import sqlalchemy
        print("✅ Dependências OK")
        return True
    except ImportError as e:
        print(f"❌ Dependência faltando: {e}")
        print("💡 Execute: pip install psycopg2-binary sqlalchemy")
        return False

# =============================================================================
# EXECUÇÃO PRINCIPAL
# =============================================================================
if __name__ == "__main__":
    print("🔍 Verificando dependências...")
    
    if not verificar_dependencias():
        input("Pressione ENTER para sair...")
        exit(1)
    
    print("📁 Verificando arquivos na pasta dados...")
    if not os.path.exists("dados"):
        print("❌ Pasta 'dados' não encontrada!")
        input("Pressione ENTER para sair...")
        exit(1)
    
    # Executar migração
    sucesso = migrar_dados()
    
    if sucesso:
        print(f"\n🎯 PRÓXIMOS PASSOS:")
        print(f"   1. Conecte ao PostgreSQL usando:")
        print(f"      Host: {DB_CONFIG['host']}, Porta: {DB_CONFIG['port']}")
        print(f"      Database: {DB_CONFIG['database']}, User: {DB_CONFIG['user']}")
        print(f"   2. Explore os schemas: dim, fato, agregado")
        print(f"   3. Execute consultas SQL nos dados!")
        print(f"   4. Use pgAdmin ou seu cliente SQL preferido")
    
    input(f"\nPressione ENTER para finalizar...")