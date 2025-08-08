-- ===============================================================
-- 🔍 ANÁLISE COMPLETA DA ESTRUTURA DO BANCO - BRASILEIRÃO
-- ===============================================================
-- Execute este script para ver toda a estrutura das tabelas

-- 📊 1. LISTAR TODAS AS TABELAS POR SCHEMA
SELECT 
    schemaname as "Schema",
    tablename as "Tabela",
    (SELECT COUNT(*) FROM information_schema.columns 
     WHERE table_schema = schemaname AND table_name = tablename) as "Colunas"
FROM pg_tables 
WHERE schemaname IN ('dim', 'fato', 'agregado')
ORDER BY schemaname, tablename;

-- ===============================================================
-- 📋 2. ESTRUTURA DETALHADA DAS TABELAS DE DIMENSÃO
-- ===============================================================

-- 2.1 DIM.ARBITROS
SELECT 'dim.arbitros' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'arbitros'
ORDER BY ordinal_position;

-- 2.2 DIM.ESTADIOS  
SELECT 'dim.estadios' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'estadios'
ORDER BY ordinal_position;

-- 2.3 DIM.EVENTOS
SELECT 'dim.eventos' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'eventos'
ORDER BY ordinal_position;

-- 2.4 DIM.JOGADORES
SELECT 'dim.jogadores' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'jogadores'
ORDER BY ordinal_position;

-- 2.5 DIM.POSICAO
SELECT 'dim.posicao' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'posicao'
ORDER BY ordinal_position;

-- 2.6 DIM.RODADA
SELECT 'dim.rodada' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'rodada'
ORDER BY ordinal_position;

-- 2.7 DIM.TECNICOS
SELECT 'dim.tecnicos' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'tecnicos'
ORDER BY ordinal_position;

-- 2.8 DIM.TIME
SELECT 'dim.time' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'dim' AND table_name = 'time'
ORDER BY ordinal_position;

-- ===============================================================
-- ⚽ 3. ESTRUTURA DETALHADA DAS TABELAS DE FATO
-- ===============================================================

-- 3.1 FATO.ARBITRAGEM
SELECT 'fato.arbitragem' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'fato' AND table_name = 'arbitragem'
ORDER BY ordinal_position;

-- 3.2 FATO.ESCALACAO
SELECT 'fato.escalacao' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'fato' AND table_name = 'escalacao'
ORDER BY ordinal_position;

-- 3.3 FATO.ESTATISTICAS_JOGADOR
SELECT 'fato.estatisticas_jogador' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'fato' AND table_name = 'estatisticas_jogador'
ORDER BY ordinal_position;

-- 3.4 FATO.EVENTOS_JOGO
SELECT 'fato.eventos_jogo' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'fato' AND table_name = 'eventos_jogo'
ORDER BY ordinal_position;

-- 3.5 FATO.JOGOS
SELECT 'fato.jogos' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'fato' AND table_name = 'jogos'
ORDER BY ordinal_position;

-- ===============================================================
-- 📈 4. ESTRUTURA DAS TABELAS AGREGADAS
-- ===============================================================

-- 4.1 AGREGADO.ARTILHARIA (se existir)
SELECT 'agregado.artilharia' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'agregado' AND table_name = 'artilharia'
ORDER BY ordinal_position;

-- 4.2 AGREGADO.CLASSIFICACAO
SELECT 'agregado.classificacao' as tabela, column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_schema = 'agregado' AND table_name = 'classificacao'
ORDER BY ordinal_position;

-- ===============================================================
-- 🔍 5. CONTAGEM DE REGISTROS POR TABELA
-- ===============================================================

SELECT 'dim.arbitros' as tabela, COUNT(*) as registros FROM dim.arbitros
UNION ALL
SELECT 'dim.estadios', COUNT(*) FROM dim.estadios
UNION ALL  
SELECT 'dim.eventos', COUNT(*) FROM dim.eventos
UNION ALL
SELECT 'dim.jogadores', COUNT(*) FROM dim.jogadores
UNION ALL
SELECT 'dim.posicao', COUNT(*) FROM dim.posicao
UNION ALL
SELECT 'dim.rodada', COUNT(*) FROM dim.rodada
UNION ALL
SELECT 'dim.tecnicos', COUNT(*) FROM dim.tecnicos
UNION ALL
SELECT 'dim.time', COUNT(*) FROM dim.time
UNION ALL
SELECT 'fato.arbitragem', COUNT(*) FROM fato.arbitragem
UNION ALL
SELECT 'fato.escalacao', COUNT(*) FROM fato.escalacao
UNION ALL
SELECT 'fato.estatisticas_jogador', COUNT(*) FROM fato.estatisticas_jogador
UNION ALL
SELECT 'fato.eventos_jogo', COUNT(*) FROM fato.eventos_jogo
UNION ALL
SELECT 'fato.jogos', COUNT(*) FROM fato.jogos
UNION ALL
SELECT 'agregado.classificacao', COUNT(*) FROM agregado.classificacao
ORDER BY tabela;

-- ===============================================================
-- 🎯 6. AMOSTRA DE DADOS DE CADA TABELA (PRIMEIRAS 3 LINHAS)
-- ===============================================================

-- Exemplo: FATO.JOGOS (principais colunas)
SELECT 'AMOSTRA - fato.jogos' as info;
SELECT id, rodada, time_mandante_nome, time_visitante_nome, gols_mandante, gols_visitante, data_jogo
FROM fato.jogos 
WHERE gols_mandante IS NOT NULL
LIMIT 3;

-- Exemplo: DIM.JOGADORES
SELECT 'AMOSTRA - dim.jogadores' as info;
SELECT id, nome, time_id, posicao_id 
FROM dim.jogadores 
LIMIT 3;

-- Exemplo: FATO.EVENTOS_JOGO
SELECT 'AMOSTRA - fato.eventos_jogo' as info;
SELECT id, jogo_id, jogador_id, evento_tipo_id, minuto, descricao
FROM fato.eventos_jogo
LIMIT 3;