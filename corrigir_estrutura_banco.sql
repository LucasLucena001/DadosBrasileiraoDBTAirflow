-- ========================================
-- CORREÇÃO COMPLETA DA ESTRUTURA DO BANCO
-- ========================================

-- Este script corrige TODOS os problemas de estrutura:
-- 1. Adiciona chaves primárias
-- 2. Cria chaves estrangeiras 
-- 3. Adiciona índices
-- 4. Cria constraints de integridade

-- ========================================
-- 1. CHAVES PRIMÁRIAS
-- ========================================

-- Dimensões
ALTER TABLE dim.arbitros ADD CONSTRAINT pk_arbitros PRIMARY KEY (id);
ALTER TABLE dim.estadios ADD CONSTRAINT pk_estadios PRIMARY KEY (id);
ALTER TABLE dim.eventos ADD CONSTRAINT pk_eventos PRIMARY KEY (id);
ALTER TABLE dim.jogadores ADD CONSTRAINT pk_jogadores PRIMARY KEY (id);
ALTER TABLE dim.posicao ADD CONSTRAINT pk_posicao PRIMARY KEY (id);
ALTER TABLE dim.rodada ADD CONSTRAINT pk_rodada PRIMARY KEY (id);
ALTER TABLE dim.tecnicos ADD CONSTRAINT pk_tecnicos PRIMARY KEY (id);
ALTER TABLE dim.time ADD CONSTRAINT pk_time PRIMARY KEY (id);

-- Fatos  
ALTER TABLE fato.jogos ADD CONSTRAINT pk_jogos PRIMARY KEY (id);
ALTER TABLE fato.escalacao ADD CONSTRAINT pk_escalacao PRIMARY KEY (id);
ALTER TABLE fato.eventos_jogo ADD CONSTRAINT pk_eventos_jogo PRIMARY KEY (id);
ALTER TABLE fato.arbitragem ADD CONSTRAINT pk_arbitragem PRIMARY KEY (id);

-- Estatísticas (chave composta)
ALTER TABLE fato.estatisticas_jogador ADD CONSTRAINT pk_estatisticas_jogador 
    PRIMARY KEY (jogo_id, jogador_id);

-- ========================================
-- 2. CHAVES ESTRANGEIRAS
-- ========================================

-- Tabela dim.jogadores
ALTER TABLE dim.jogadores 
    ADD CONSTRAINT fk_jogadores_time 
    FOREIGN KEY (time_id) REFERENCES dim.time(id);

ALTER TABLE dim.jogadores 
    ADD CONSTRAINT fk_jogadores_posicao 
    FOREIGN KEY (posicao_id) REFERENCES dim.posicao(id);

-- Tabela dim.time
ALTER TABLE dim.time 
    ADD CONSTRAINT fk_time_tecnico 
    FOREIGN KEY (tecnico_id) REFERENCES dim.tecnicos(id);

ALTER TABLE dim.time 
    ADD CONSTRAINT fk_time_estadio 
    FOREIGN KEY (estadio_id) REFERENCES dim.estadios(id);

-- Tabela fato.jogos
ALTER TABLE fato.jogos 
    ADD CONSTRAINT fk_jogos_rodada 
    FOREIGN KEY (rodada_id) REFERENCES dim.rodada(id);

ALTER TABLE fato.jogos 
    ADD CONSTRAINT fk_jogos_time_mandante 
    FOREIGN KEY (time_mandante_id) REFERENCES dim.time(id);

ALTER TABLE fato.jogos 
    ADD CONSTRAINT fk_jogos_time_visitante 
    FOREIGN KEY (time_visitante_id) REFERENCES dim.time(id);

ALTER TABLE fato.jogos 
    ADD CONSTRAINT fk_jogos_estadio 
    FOREIGN KEY (estadio_id) REFERENCES dim.estadios(id);

-- Tabela fato.escalacao
ALTER TABLE fato.escalacao 
    ADD CONSTRAINT fk_escalacao_jogo 
    FOREIGN KEY (jogo_id) REFERENCES fato.jogos(id);

ALTER TABLE fato.escalacao 
    ADD CONSTRAINT fk_escalacao_jogador 
    FOREIGN KEY (jogador_id) REFERENCES dim.jogadores(id);

ALTER TABLE fato.escalacao 
    ADD CONSTRAINT fk_escalacao_time 
    FOREIGN KEY (time_id) REFERENCES dim.time(id);

ALTER TABLE fato.escalacao 
    ADD CONSTRAINT fk_escalacao_posicao 
    FOREIGN KEY (posicao_id) REFERENCES dim.posicao(id);

-- Tabela fato.eventos_jogo
ALTER TABLE fato.eventos_jogo 
    ADD CONSTRAINT fk_eventos_jogo 
    FOREIGN KEY (jogo_id) REFERENCES fato.jogos(id);

ALTER TABLE fato.eventos_jogo 
    ADD CONSTRAINT fk_eventos_jogador 
    FOREIGN KEY (jogador_id) REFERENCES dim.jogadores(id);

ALTER TABLE fato.eventos_jogo 
    ADD CONSTRAINT fk_eventos_time 
    FOREIGN KEY (time_id) REFERENCES dim.time(id);

ALTER TABLE fato.eventos_jogo 
    ADD CONSTRAINT fk_eventos_tipo 
    FOREIGN KEY (evento_tipo_id) REFERENCES dim.eventos(id);

-- Tabela fato.arbitragem
ALTER TABLE fato.arbitragem 
    ADD CONSTRAINT fk_arbitragem_jogo 
    FOREIGN KEY (jogo_id) REFERENCES fato.jogos(id);

ALTER TABLE fato.arbitragem 
    ADD CONSTRAINT fk_arbitragem_principal 
    FOREIGN KEY (arbitro_principal_id) REFERENCES dim.arbitros(id);

ALTER TABLE fato.arbitragem 
    ADD CONSTRAINT fk_arbitragem_assistente1 
    FOREIGN KEY (arbitro_assistente1_id) REFERENCES dim.arbitros(id);

ALTER TABLE fato.arbitragem 
    ADD CONSTRAINT fk_arbitragem_assistente2 
    FOREIGN KEY (arbitro_assistente2_id) REFERENCES dim.arbitros(id);

ALTER TABLE fato.arbitragem 
    ADD CONSTRAINT fk_arbitragem_var 
    FOREIGN KEY (arbitro_var_id) REFERENCES dim.arbitros(id);

ALTER TABLE fato.arbitragem 
    ADD CONSTRAINT fk_arbitragem_quarto 
    FOREIGN KEY (quarto_arbitro_id) REFERENCES dim.arbitros(id);

-- Tabela fato.estatisticas_jogador
ALTER TABLE fato.estatisticas_jogador 
    ADD CONSTRAINT fk_estatisticas_jogo 
    FOREIGN KEY (jogo_id) REFERENCES fato.jogos(id);

ALTER TABLE fato.estatisticas_jogador 
    ADD CONSTRAINT fk_estatisticas_jogador 
    FOREIGN KEY (jogador_id) REFERENCES dim.jogadores(id);

ALTER TABLE fato.estatisticas_jogador 
    ADD CONSTRAINT fk_estatisticas_time 
    FOREIGN KEY (time_id) REFERENCES dim.time(id);

ALTER TABLE fato.estatisticas_jogador 
    ADD CONSTRAINT fk_estatisticas_adversario 
    FOREIGN KEY (adversario_id) REFERENCES dim.time(id);

ALTER TABLE fato.estatisticas_jogador 
    ADD CONSTRAINT fk_estatisticas_rodada 
    FOREIGN KEY (rodada_id) REFERENCES dim.rodada(id);

-- ========================================
-- 3. ÍNDICES PARA PERFORMANCE
-- ========================================

-- Índices em colunas de busca frequente
CREATE INDEX idx_jogadores_time ON dim.jogadores(time_id);
CREATE INDEX idx_jogadores_posicao ON dim.jogadores(posicao_id);
CREATE INDEX idx_jogadores_nome ON dim.jogadores(nome);

CREATE INDEX idx_jogos_rodada ON fato.jogos(rodada_id);
CREATE INDEX idx_jogos_times ON fato.jogos(time_mandante_id, time_visitante_id);
CREATE INDEX idx_jogos_data ON fato.jogos(turno);

CREATE INDEX idx_escalacao_jogo ON fato.escalacao(jogo_id);
CREATE INDEX idx_escalacao_jogador ON fato.escalacao(jogador_id);
CREATE INDEX idx_escalacao_time ON fato.escalacao(time_id);

CREATE INDEX idx_eventos_jogo ON fato.eventos_jogo(jogo_id);
CREATE INDEX idx_eventos_jogador ON fato.eventos_jogo(jogador_id);
CREATE INDEX idx_eventos_tipo ON fato.eventos_jogo(evento_tipo_id);

CREATE INDEX idx_estatisticas_jogo ON fato.estatisticas_jogador(jogo_id);
CREATE INDEX idx_estatisticas_jogador ON fato.estatisticas_jogador(jogador_id);
CREATE INDEX idx_estatisticas_time ON fato.estatisticas_jogador(time_id);

-- ========================================
-- 4. CONSTRAINTS DE INTEGRIDADE
-- ========================================

-- Garantir valores válidos
ALTER TABLE fato.jogos 
    ADD CONSTRAINT chk_gols_positivos 
    CHECK (gols_mandante >= 0 AND gols_visitante >= 0);

ALTER TABLE fato.escalacao 
    ADD CONSTRAINT chk_minutos_validos 
    CHECK (minutos_jogados >= 0 AND minutos_jogados <= 120);

ALTER TABLE fato.estatisticas_jogador 
    ADD CONSTRAINT chk_gols_cartoes_positivos 
    CHECK (gols >= 0 AND cartoes_amarelos >= 0 AND cartoes_vermelhos >= 0);

ALTER TABLE dim.jogadores 
    ADD CONSTRAINT chk_idade_valida 
    CHECK (idade >= 16 AND idade <= 50);

-- Garantir unicidade onde necessário
CREATE UNIQUE INDEX idx_unique_time_nome ON dim.time(nome);
CREATE UNIQUE INDEX idx_unique_jogador_nome_time ON dim.jogadores(nome, time_id);

-- ========================================
-- 5. COMENTÁRIOS PARA DOCUMENTAÇÃO
-- ========================================

COMMENT ON SCHEMA dim IS 'Dimensões - Dados mestres e de referência';
COMMENT ON SCHEMA fato IS 'Fatos - Transações e eventos do campeonato';
COMMENT ON SCHEMA agregado IS 'Agregados - Relatórios e tabelas sumarizadas';

COMMENT ON TABLE dim.time IS 'Times participantes do Brasileirão Série A';
COMMENT ON TABLE dim.jogadores IS 'Jogadores de todos os times';
COMMENT ON TABLE fato.jogos IS 'Partidas disputadas no campeonato';
COMMENT ON TABLE fato.escalacao IS 'Escalações de cada jogo';
COMMENT ON TABLE agregado.classificacao IS 'Classificação atual dos times';

-- ========================================
-- FINALIZAÇÃO
-- ========================================

-- Analisar tabelas para otimizar performance
ANALYZE;