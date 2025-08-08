-- ===================================================================
-- 🎯 DEMONSTRAÇÃO DO SISTEMA TÁTICO - CONSULTAS DE EXEMPLO
-- ===================================================================
-- Execute essas consultas para ver o poder do sistema!
-- ===================================================================

-- 🏆 1. CLASSIFICAÇÃO ATUAL COM ESTATÍSTICAS AVANÇADAS
SELECT 
    ROW_NUMBER() OVER (ORDER BY pontos DESC, gols_marcados - gols_sofridos DESC) as "POS",
    time_nome as "TIME",
    jogos as "J",
    vitorias as "V", 
    empates as "E", 
    derrotas as "D",
    gols_marcados as "GM",
    gols_sofridos as "GS",
    (gols_marcados - gols_sofridos) as "SG",
    pontos as "PTS",
    ROUND((pontos::numeric / (jogos * 3)) * 100, 1) as "APROVEITAMENTO%"
FROM agregado.classificacao
WHERE jogos > 0
ORDER BY pontos DESC, (gols_marcados - gols_sofridos) DESC
LIMIT 10;

-- ⚽ 2. GOLEADORES E SUAS ESTATÍSTICAS COMPLETAS
SELECT 
    j.nome as "ARTILHEIRO",
    t.nome as "TIME",
    p.nome as "POSIÇÃO",
    COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END) as "GOLS",
    COUNT(CASE WHEN ev.nome = 'Assistência' THEN 1 END) as "ASSISTS",
    COUNT(DISTINCT e.jogo_id) as "JOGOS",
    ROUND(COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END)::numeric / 
          NULLIF(COUNT(DISTINCT e.jogo_id), 0), 2) as "MÉDIA_GOLS",
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as "AMARELOS"
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN dim.posicao p ON j.posicao_id = p.id
JOIN fato.eventos_jogo e ON j.id = e.jogador_id
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.nome, t.nome, p.nome
HAVING COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END) >= 3
ORDER BY "GOLS" DESC, "ASSISTS" DESC
LIMIT 10;

-- 👨‍⚖️ 3. PERFIL COMPLETO DOS ÁRBITROS
SELECT 
    ar.nome as "ÁRBITRO",
    COUNT(a.jogo_id) as "JOGOS",
    ROUND(AVG(a.cartoes_amarelos_total), 2) as "MÉDIA_AMARELOS",
    ROUND(AVG(a.cartoes_vermelhos_total), 2) as "MÉDIA_VERMELHOS",
    ROUND(AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total), 2) as "RIGOR_TOTAL",
    ROUND(AVG(j.gols_mandante + j.gols_visitante), 2) as "MÉDIA_GOLS",
    ROUND((COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END)::numeric / 
           COUNT(a.jogo_id)) * 100, 1) as "VANTAGEM_CASA%"
FROM dim.arbitros ar
JOIN fato.arbitragem a ON ar.id = a.arbitro_principal_id
JOIN fato.jogos j ON a.jogo_id = j.id
WHERE j.gols_mandante IS NOT NULL AND j.rodada <= 13
GROUP BY ar.nome
HAVING COUNT(a.jogo_id) >= 4
ORDER BY "RIGOR_TOTAL" DESC, "JOGOS" DESC;

-- 🏟️ 4. FATOR CASA - TIMES MAIS FORTES EM CASA
WITH casa_fora AS (
    SELECT 
        t.nome as time_nome,
        -- Casa
        COUNT(CASE WHEN j.time_mandante_nome = t.nome THEN 1 END) as jogos_casa,
        AVG(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_mandante END) as gols_casa,
        COUNT(CASE WHEN j.time_mandante_nome = t.nome AND j.gols_mandante > j.gols_visitante THEN 1 END) as vitorias_casa,
        -- Fora
        COUNT(CASE WHEN j.time_visitante_nome = t.nome THEN 1 END) as jogos_fora,
        AVG(CASE WHEN j.time_visitante_nome = t.nome THEN j.gols_visitante END) as gols_fora,
        COUNT(CASE WHEN j.time_visitante_nome = t.nome AND j.gols_visitante > j.gols_mandante THEN 1 END) as vitorias_fora
    FROM dim.time t
    JOIN fato.jogos j ON (j.time_mandante_nome = t.nome OR j.time_visitante_nome = t.nome)
    WHERE j.gols_mandante IS NOT NULL AND j.rodada <= 13
    GROUP BY t.nome
)
SELECT 
    time_nome as "TIME",
    jogos_casa as "JOGOS_CASA",
    ROUND(gols_casa, 2) as "MÉDIA_GOLS_CASA",
    ROUND((vitorias_casa::numeric / jogos_casa) * 100, 1) as "VITÓRIAS_CASA%",
    jogos_fora as "JOGOS_FORA", 
    ROUND(gols_fora, 2) as "MÉDIA_GOLS_FORA",
    ROUND((vitorias_fora::numeric / jogos_fora) * 100, 1) as "VITÓRIAS_FORA%",
    ROUND(gols_casa - gols_fora, 2) as "DIFERENÇA_CASA"
FROM casa_fora
WHERE jogos_casa >= 5 AND jogos_fora >= 5
ORDER BY "DIFERENÇA_CASA" DESC;

-- 🔥 5. CONFRONTOS MAIS EMOCIONANTES (MAIS GOLS)
SELECT 
    j.time_mandante_nome as "MANDANTE",
    j.gols_mandante as "GOLS_M",
    j.gols_visitante as "GOLS_V", 
    j.time_visitante_nome as "VISITANTE",
    (j.gols_mandante + j.gols_visitante) as "TOTAL_GOLS",
    j.rodada as "RODADA",
    j.data_jogo as "DATA",
    ar.nome as "ÁRBITRO"
FROM fato.jogos j
JOIN fato.arbitragem a ON j.id = a.jogo_id
JOIN dim.arbitros ar ON a.arbitro_principal_id = ar.id
WHERE j.gols_mandante IS NOT NULL AND j.rodada <= 13
ORDER BY (j.gols_mandante + j.gols_visitante) DESC, j.rodada DESC
LIMIT 10;

-- ⚠️ 6. JOGADORES EM SITUAÇÃO DISCIPLINAR CRÍTICA
SELECT 
    j.nome as "JOGADOR",
    t.nome as "TIME",
    p.nome as "POSIÇÃO",
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as "AMARELOS",
    COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) as "VERMELHOS",
    CASE 
        WHEN COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) >= 3 THEN '🔴 SUSPENSO'
        WHEN COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) = 2 THEN '⚠️ ÚLTIMO AVISO'
        WHEN COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) > 0 THEN '🔴 EXPULSO'
        ELSE '✅ SITUAÇÃO OK'
    END as "STATUS_DISCIPLINAR"
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN dim.posicao p ON j.posicao_id = p.id
LEFT JOIN fato.eventos_jogo e ON j.id = e.jogador_id
LEFT JOIN dim.eventos ev ON e.evento_tipo_id = ev.id AND ev.nome IN ('Cartão Amarelo', 'Cartão Vermelho')
LEFT JOIN fato.jogos jo ON e.jogo_id = jo.id AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.nome, t.nome, p.nome
HAVING COUNT(CASE WHEN ev.nome IN ('Cartão Amarelo', 'Cartão Vermelho') THEN 1 END) >= 2
ORDER BY "AMARELOS" DESC, "VERMELHOS" DESC;

-- 📊 7. ESTATÍSTICAS POR RODADA - EVOLUÇÃO DO CAMPEONATO
SELECT 
    r.numero as "RODADA",
    COUNT(j.id) as "JOGOS_REALIZADOS",
    SUM(j.gols_mandante + j.gols_visitante) as "TOTAL_GOLS",
    ROUND(AVG(j.gols_mandante + j.gols_visitante), 2) as "MÉDIA_GOLS",
    COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END) as "VITÓRIAS_CASA",
    COUNT(CASE WHEN j.gols_mandante = j.gols_visitante THEN 1 END) as "EMPATES",
    COUNT(CASE WHEN j.gols_mandante < j.gols_visitante THEN 1 END) as "VITÓRIAS_FORA",
    ROUND((COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END)::numeric / 
           COUNT(j.id)) * 100, 1) as "FATOR_CASA%"
FROM dim.rodada r
LEFT JOIN fato.jogos j ON r.numero = j.rodada AND j.gols_mandante IS NOT NULL
WHERE r.numero <= 13
GROUP BY r.numero
ORDER BY r.numero;

-- 🎯 8. TIMES MAIS EFICIENTES OFENSIVAMENTE
SELECT 
    time_nome as "TIME",
    gols_marcados as "GOLS_MARCADOS",
    jogos as "JOGOS",
    ROUND(gols_marcados::numeric / jogos, 2) as "MÉDIA_GOLS",
    ROUND((gols_marcados::numeric / (SELECT SUM(gols_marcados) FROM agregado.classificacao WHERE jogos > 0)) * 100, 2) as "%_GOLS_CAMPEONATO"
FROM agregado.classificacao
WHERE jogos > 0
ORDER BY "MÉDIA_GOLS" DESC
LIMIT 10;

-- 🛡️ 9. DEFESAS MAIS SÓLIDAS
SELECT 
    time_nome as "TIME",
    gols_sofridos as "GOLS_SOFRIDOS",
    jogos as "JOGOS",
    ROUND(gols_sofridos::numeric / jogos, 2) as "MÉDIA_SOFRIDA",
    CASE 
        WHEN gols_sofridos::numeric / jogos < 1.0 THEN '🛡️ EXCELENTE'
        WHEN gols_sofridos::numeric / jogos < 1.5 THEN '✅ BOA'
        WHEN gols_sofridos::numeric / jogos < 2.0 THEN '⚠️ REGULAR'
        ELSE '❌ FRÁGIL'
    END as "CLASSIFICAÇÃO_DEFENSIVA"
FROM agregado.classificacao
WHERE jogos > 0
ORDER BY "MÉDIA_SOFRIDA" ASC;

-- 🏟️ 10. ESTÁDIOS COM MAIS GOLS
SELECT 
    e.nome as "ESTÁDIO",
    COUNT(j.id) as "JOGOS",
    SUM(j.gols_mandante + j.gols_visitante) as "TOTAL_GOLS",
    ROUND(AVG(j.gols_mandante + j.gols_visitante), 2) as "MÉDIA_GOLS",
    COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END) as "VITÓRIAS_MANDANTE",
    ROUND((COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END)::numeric / 
           COUNT(j.id)) * 100, 1) as "FATOR_CASA%"
FROM fato.jogos j
JOIN dim.estadios e ON j.estadio_id = e.id
WHERE j.gols_mandante IS NOT NULL AND j.rodada <= 13
GROUP BY e.nome
HAVING COUNT(j.id) >= 3
ORDER BY "MÉDIA_GOLS" DESC, "TOTAL_GOLS" DESC;