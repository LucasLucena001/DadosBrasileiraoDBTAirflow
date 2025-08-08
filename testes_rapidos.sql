-- ============================================
-- 🚀 TESTES RÁPIDOS - COPIE E COLE NO PSQL
-- ============================================

-- 🏆 1. CLASSIFICAÇÃO ATUAL (TOP 10)
SELECT 
    ROW_NUMBER() OVER (ORDER BY pontos DESC, gols_marcados - gols_sofridos DESC) as pos,
    time_nome as "Time",
    jogos as "J",
    pontos as "Pts",
    gols_pro as "GM", 
    gols_contra as "GS",
    saldo_gols as "SG"
FROM agregado.classificacao 
ORDER BY pontos DESC, saldo_gols DESC 
LIMIT 10;

-- ⚽ 2. TOP 10 ARTILHEIROS
SELECT 
    j.nome as "Artilheiro",
    t.nome as "Time",
    COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END) as "Gols"
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN fato.eventos_jogo e ON j.id = e.jogador_id
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE ev.nome = 'Gol' AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.nome, t.nome
ORDER BY "Gols" DESC
LIMIT 10;

-- 🟨 3. JOGADORES COM MAIS CARTÕES
SELECT 
    j.nome as "Jogador",
    t.nome as "Time",
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as "Amarelos",
    COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) as "Vermelhos"
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN fato.eventos_jogo e ON j.id = e.jogador_id
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE ev.nome IN ('Cartão Amarelo', 'Cartão Vermelho') 
  AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.nome, t.nome
ORDER BY "Amarelos" DESC, "Vermelhos" DESC
LIMIT 10;

-- 👨‍⚖️ 4. ÁRBITROS MAIS RIGOROSOS
SELECT 
    ar.nome as "Árbitro",
    COUNT(a.jogo_id) as "Jogos",
    AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total)::numeric(4,2) as "Cartões/Jogo"
FROM dim.arbitros ar
JOIN fato.arbitragem a ON ar.id = a.arbitro_principal_id
JOIN fato.jogos j ON a.jogo_id = j.id
WHERE j.gols_mandante IS NOT NULL AND j.rodada <= 13
GROUP BY ar.nome
HAVING COUNT(a.jogo_id) >= 3
ORDER BY "Cartões/Jogo" DESC
LIMIT 10;

-- 🏟️ 5. PERFORMANCE EM CASA VS FORA (TIME ESPECÍFICO)
-- Troque 'Flamengo' pelo time desejado
SELECT 
    'Casa' as "Local",
    COUNT(*) as "Jogos",
    AVG(j.gols_mandante)::numeric(3,2) as "Média Gols",
    COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END) as "Vitórias"
FROM fato.jogos j
WHERE j.time_mandante_nome = 'Flamengo' 
  AND j.gols_mandante IS NOT NULL AND j.rodada <= 13

UNION ALL

SELECT 
    'Fora' as "Local",
    COUNT(*) as "Jogos",
    AVG(j.gols_visitante)::numeric(3,2) as "Média Gols",
    COUNT(CASE WHEN j.gols_visitante > j.gols_mandante THEN 1 END) as "Vitórias"
FROM fato.jogos j
WHERE j.time_visitante_nome = 'Flamengo' 
  AND j.gols_mandante IS NOT NULL AND j.rodada <= 13;

-- 📊 6. ESTATÍSTICAS GERAIS DO CAMPEONATO
SELECT 
    'Total de Jogos' as "Estatística",
    COUNT(*)::text as "Valor"
FROM fato.jogos 
WHERE gols_mandante IS NOT NULL AND rodada <= 13

UNION ALL

SELECT 
    'Total de Gols',
    SUM(gols_mandante + gols_visitante)::text
FROM fato.jogos 
WHERE gols_mandante IS NOT NULL AND rodada <= 13

UNION ALL

SELECT 
    'Média de Gols/Jogo',
    ROUND(AVG(gols_mandante + gols_visitante), 2)::text
FROM fato.jogos 
WHERE gols_mandante IS NOT NULL AND rodada <= 13

UNION ALL

SELECT 
    'Vitórias Mandante (%)',
    ROUND((COUNT(CASE WHEN gols_mandante > gols_visitante THEN 1 END)::numeric / COUNT(*)) * 100, 1)::text
FROM fato.jogos 
WHERE gols_mandante IS NOT NULL AND rodada <= 13;

-- ⚡ 7. PRÓXIMOS JOGOS (SEM RESULTADO)
SELECT 
    j.rodada as "Rodada",
    j.time_mandante_nome as "Mandante",
    j.time_visitante_nome as "Visitante",
    e.nome as "Estádio",
    j.data_jogo as "Data"
FROM fato.jogos j
JOIN dim.estadios e ON j.estadio_id = e.id
WHERE j.gols_mandante IS NULL
ORDER BY j.rodada, j.data_jogo
LIMIT 10;

-- 🔝 8. TIMES COM MELHOR ATAQUE
SELECT 
    time_nome as "Time",
    gols_pro as "Gols Marcados",
    ROUND(gols_pro::numeric / jogos, 2) as "Média/Jogo"
FROM agregado.classificacao
WHERE jogos > 0
ORDER BY gols_pro DESC
LIMIT 10;

-- 🛡️ 9. TIMES COM MELHOR DEFESA
SELECT 
    time_nome as "Time",
    gols_contra as "Gols Sofridos",
    ROUND(gols_contra::numeric / jogos, 2) as "Média/Jogo"
FROM agregado.classificacao
WHERE jogos > 0
ORDER BY gols_contra ASC
LIMIT 10;

-- 🎯 10. CONFRONTO ESPECÍFICO (HISTÓRICO)
-- Troque os times desejados
SELECT 
    j.rodada as "Rodada",
    j.time_mandante_nome as "Mandante",
    j.gols_mandante as "GM",
    j.gols_visitante as "GV",
    j.time_visitante_nome as "Visitante",
    CASE 
        WHEN j.gols_mandante > j.gols_visitante THEN j.time_mandante_nome
        WHEN j.gols_visitante > j.gols_mandante THEN j.time_visitante_nome
        ELSE 'Empate'
    END as "Vencedor"
FROM fato.jogos j
WHERE ((j.time_mandante_nome = 'Flamengo' AND j.time_visitante_nome = 'Vasco da Gama')
    OR (j.time_mandante_nome = 'Vasco da Gama' AND j.time_visitante_nome = 'Flamengo'))
  AND j.gols_mandante IS NOT NULL
ORDER BY j.rodada;