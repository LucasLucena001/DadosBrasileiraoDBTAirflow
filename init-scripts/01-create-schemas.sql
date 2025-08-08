-- ========================================
-- INICIALIZAÇÃO DO BANCO BRASILEIRÃO SÉRIE A
-- ========================================

-- Conectar ao banco brasileirao_db
\c brasileirao_db;

-- Criar extensões úteis
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";

-- Criar schemas organizacionais
CREATE SCHEMA IF NOT EXISTS dim;
CREATE SCHEMA IF NOT EXISTS fato;
CREATE SCHEMA IF NOT EXISTS agregado;

-- Comentários nos schemas
COMMENT ON SCHEMA dim IS 'Tabelas dimensão do Brasileirão Série A';
COMMENT ON SCHEMA fato IS 'Tabelas fato com transações e eventos';
COMMENT ON SCHEMA agregado IS 'Tabelas agregadas e relatórios';

-- Criar usuário de aplicação com permissões adequadas
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'app_brasileirao') THEN
        CREATE USER app_brasileirao WITH PASSWORD 'app2024';
    END IF;
END
$$;

-- Conceder permissões nos schemas
GRANT USAGE ON SCHEMA dim TO app_brasileirao;
GRANT USAGE ON SCHEMA fato TO app_brasileirao;
GRANT USAGE ON SCHEMA agregado TO app_brasileirao;

GRANT CREATE ON SCHEMA dim TO app_brasileirao;
GRANT CREATE ON SCHEMA fato TO app_brasileirao;
GRANT CREATE ON SCHEMA agregado TO app_brasileirao;

-- Conceder permissões nas tabelas futuras
ALTER DEFAULT PRIVILEGES IN SCHEMA dim GRANT ALL ON TABLES TO app_brasileirao;
ALTER DEFAULT PRIVILEGES IN SCHEMA fato GRANT ALL ON TABLES TO app_brasileirao;
ALTER DEFAULT PRIVILEGES IN SCHEMA agregado GRANT ALL ON TABLES TO app_brasileirao;

-- Conceder permissões nas sequências futuras
ALTER DEFAULT PRIVILEGES IN SCHEMA dim GRANT ALL ON SEQUENCES TO app_brasileirao;
ALTER DEFAULT PRIVILEGES IN SCHEMA fato GRANT ALL ON SEQUENCES TO app_brasileirao;
ALTER DEFAULT PRIVILEGES IN SCHEMA agregado GRANT ALL ON SEQUENCES TO app_brasileirao;

-- Log de inicialização
INSERT INTO pg_stat_statements_info (dealloc) VALUES (0);

-- Mensagem de conclusão
SELECT 'Banco Brasileirão Série A inicializado com sucesso!' AS status;