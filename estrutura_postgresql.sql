-- ========================================
-- ESTRUTURA DO BANCO BRASILEIRÃO SÉRIE A
-- ========================================

-- Criar schemas
CREATE SCHEMA IF NOT EXISTS dim;
CREATE SCHEMA IF NOT EXISTS fato;
CREATE SCHEMA IF NOT EXISTS agregado;

-- DIMENSÕES
-- dim.arbitros (45 registros)
-- dim.estadios (18 registros)
-- dim.eventos (18 registros)
-- dim.jogadores (419 registros)
-- dim.posicao (13 registros)
-- dim.rodada (38 registros)
-- dim.tecnicos (20 registros)
-- dim.time (20 registros)

-- FATOS
-- fato.arbitragem (380 registros)
-- fato.escalacao (12,401 registros)
-- fato.estatisticas_jogador (2,321 registros)
-- fato.eventos_jogo (839 registros)
-- fato.jogos (380 registros)

-- AGREGADAS
-- agregado.artilharia (146 registros)
-- agregado.classificacao (20 registros)
