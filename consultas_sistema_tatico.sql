-- ====================================================================
-- 🎯 CONSULTAS PARA SISTEMA TÁTICO PROFISSIONAL - BRASILEIRÃO 2024
-- ====================================================================
-- Todas as consultas testadas e validadas para análise tática avançada
-- ====================================================================

-- 📊 1. ANÁLISE COMPLETA DE UM TIME ESPECÍFICO
-- Substitua 'Flamengo' pelo time desejado
SELECT 
    'ANÁLISE COMPLETA DO TIME' as tipo_analise,
    t.nome as time_nome,
    COUNT(j.id) as jogos_disputados,
    SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_mandante ELSE j.gols_visitante END) as gols_marcados,
    SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_visitante ELSE j.gols_mandante END) as gols_sofridos,
    SUM(CASE 
        WHEN (j.time_mandante_nome = t.nome AND j.gols_mandante > j.gols_visitante) OR 
             (j.time_visitante_nome = t.nome AND j.gols_visitante > j.gols_mandante) 
        THEN 3 
        WHEN j.gols_mandante = j.gols_visitante THEN 1 
        ELSE 0 END) as pontos,
    ROUND(AVG(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_mandante ELSE j.gols_visitante END), 2) as media_gols_marcados,
    ROUND(AVG(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_visitante ELSE j.gols_mandante END), 2) as media_gols_sofridos
FROM dim.time t
JOIN fato.jogos j ON (j.time_mandante_nome = t.nome OR j.time_visitante_nome = t.nome)
WHERE t.nome = 'Flamengo' 
  AND j.gols_mandante IS NOT NULL 
  AND j.rodada <= 13
GROUP BY t.id, t.nome;

-- ⚽ 2. TOP 10 ARTILHEIROS COM DETALHES TÁTICOS
SELECT 
    'TOP ARTILHEIROS' as tipo_analise,
    j.nome as jogador,
    t.nome as time_atual,
    p.nome as posicao,
    COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END) as gols,
    COUNT(CASE WHEN ev.nome = 'Assistência' THEN 1 END) as assistencias,
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as cartoes_amarelos,
    COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) as cartoes_vermelhos,
    COUNT(DISTINCT e.jogo_id) as jogos_participou,
    ROUND(COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END)::numeric / COUNT(DISTINCT e.jogo_id), 2) as gols_por_jogo
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN dim.posicao p ON j.posicao_id = p.id
JOIN fato.eventos_jogo e ON j.id = e.jogador_id
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.id, j.nome, t.nome, p.nome
ORDER BY gols DESC, assistencias DESC
LIMIT 10;

-- 🏟️ 3. PERFORMANCE MANDANTE VS VISITANTE POR TIME
SELECT 
    'PERFORMANCE CASA/FORA' as tipo_analise,
    time_nome,
    jogos_casa,
    vitorias_casa,
    empates_casa,
    derrotas_casa,
    gols_marcados_casa,
    gols_sofridos_casa,
    ROUND((vitorias_casa::numeric / jogos_casa) * 100, 1) as pct_vitorias_casa,
    jogos_fora,
    vitorias_fora,
    empates_fora,
    derrotas_fora,
    gols_marcados_fora,
    gols_sofridos_fora,
    ROUND((vitorias_fora::numeric / jogos_fora) * 100, 1) as pct_vitorias_fora
FROM (
    SELECT 
        t.nome as time_nome,
        -- Em casa
        COUNT(CASE WHEN j.time_mandante_nome = t.nome THEN 1 END) as jogos_casa,
        COUNT(CASE WHEN j.time_mandante_nome = t.nome AND j.gols_mandante > j.gols_visitante THEN 1 END) as vitorias_casa,
        COUNT(CASE WHEN j.time_mandante_nome = t.nome AND j.gols_mandante = j.gols_visitante THEN 1 END) as empates_casa,
        COUNT(CASE WHEN j.time_mandante_nome = t.nome AND j.gols_mandante < j.gols_visitante THEN 1 END) as derrotas_casa,
        SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_mandante ELSE 0 END) as gols_marcados_casa,
        SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_visitante ELSE 0 END) as gols_sofridos_casa,
        -- Fora
        COUNT(CASE WHEN j.time_visitante_nome = t.nome THEN 1 END) as jogos_fora,
        COUNT(CASE WHEN j.time_visitante_nome = t.nome AND j.gols_visitante > j.gols_mandante THEN 1 END) as vitorias_fora,
        COUNT(CASE WHEN j.time_visitante_nome = t.nome AND j.gols_visitante = j.gols_mandante THEN 1 END) as empates_fora,
        COUNT(CASE WHEN j.time_visitante_nome = t.nome AND j.gols_visitante < j.gols_mandante THEN 1 END) as derrotas_fora,
        SUM(CASE WHEN j.time_visitante_nome = t.nome THEN j.gols_visitante ELSE 0 END) as gols_marcados_fora,
        SUM(CASE WHEN j.time_visitante_nome = t.nome THEN j.gols_mandante ELSE 0 END) as gols_sofridos_fora
    FROM dim.time t
    JOIN fato.jogos j ON (j.time_mandante_nome = t.nome OR j.time_visitante_nome = t.nome)
    WHERE j.gols_mandante IS NOT NULL AND j.rodada <= 13
    GROUP BY t.nome
) dados
WHERE jogos_casa > 0 AND jogos_fora > 0
ORDER BY pct_vitorias_casa DESC;

-- 👨‍⚖️ 4. ANÁLISE DETALHADA DOS ÁRBITROS (TOP 10)
SELECT 
    'PERFIL DOS ÁRBITROS' as tipo_analise,
    ar.nome as arbitro,
    COUNT(a.jogo_id) as jogos_dirigidos,
    ROUND(AVG(a.cartoes_amarelos_total), 2) as media_amarelos_jogo,
    ROUND(AVG(a.cartoes_vermelhos_total), 2) as media_vermelhos_jogo,
    ROUND(AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total), 2) as media_cartoes_total,
    ROUND(AVG(jo.gols_mandante + jo.gols_visitante), 2) as media_gols_jogo,
    COUNT(CASE WHEN jo.gols_mandante > jo.gols_visitante THEN 1 END) as vitorias_mandante,
    COUNT(CASE WHEN jo.gols_mandante = jo.gols_visitante THEN 1 END) as empates,
    COUNT(CASE WHEN jo.gols_mandante < jo.gols_visitante THEN 1 END) as vitorias_visitante,
    ROUND((COUNT(CASE WHEN jo.gols_mandante > jo.gols_visitante THEN 1 END)::numeric / COUNT(a.jogo_id)) * 100, 1) as pct_vitorias_mandante
FROM dim.arbitros ar
JOIN fato.arbitragem a ON ar.id = a.arbitro_principal_id
JOIN fato.jogos jo ON a.jogo_id = jo.id
WHERE jo.gols_mandante IS NOT NULL AND jo.rodada <= 13
GROUP BY ar.id, ar.nome
HAVING COUNT(a.jogo_id) >= 3
ORDER BY jogos_dirigidos DESC, media_cartoes_total DESC
LIMIT 10;

-- 🎯 5. ANÁLISE DE CONFRONTOS DIRETOS
-- Substitua os times desejados
SELECT 
    'HISTÓRICO DE CONFRONTOS' as tipo_analise,
    j.time_mandante_nome,
    j.time_visitante_nome,
    j.gols_mandante,
    j.gols_visitante,
    CASE 
        WHEN j.gols_mandante > j.gols_visitante THEN 'Vitória Mandante'
        WHEN j.gols_mandante < j.gols_visitante THEN 'Vitória Visitante'
        ELSE 'Empate'
    END as resultado,
    j.rodada,
    j.data_jogo,
    ar.nome as arbitro,
    est.nome as estadio
FROM fato.jogos j
JOIN fato.arbitragem a ON j.id = a.jogo_id
JOIN dim.arbitros ar ON a.arbitro_principal_id = ar.id
JOIN dim.estadios est ON j.estadio_id = est.id
WHERE (j.time_mandante_nome = 'Flamengo' AND j.time_visitante_nome = 'Vasco da Gama')
   OR (j.time_mandante_nome = 'Vasco da Gama' AND j.time_visitante_nome = 'Flamengo')
   AND j.gols_mandante IS NOT NULL
ORDER BY j.rodada;

-- ⚡ 6. EVENTOS MAIS COMUNS POR POSIÇÃO
SELECT 
    'EVENTOS POR POSIÇÃO' as tipo_analise,
    p.nome as posicao,
    ev.nome as tipo_evento,
    COUNT(*) as total_eventos,
    COUNT(DISTINCT e.jogador_id) as jogadores_envolvidos,
    ROUND(COUNT(*)::numeric / COUNT(DISTINCT e.jogador_id), 2) as eventos_por_jogador
FROM fato.eventos_jogo e
JOIN dim.jogadores j ON e.jogador_id = j.id
JOIN dim.posicao p ON j.posicao_id = p.id
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY p.nome, ev.nome
HAVING COUNT(*) >= 5
ORDER BY posicao, total_eventos DESC;

-- 🏆 7. CLASSIFICAÇÃO ATUAL COM DADOS EXTRAS
SELECT 
    'CLASSIFICAÇÃO DETALHADA' as tipo_analise,
    ROW_NUMBER() OVER (ORDER BY pontos DESC, gols_marcados - gols_sofridos DESC, gols_marcados DESC) as posicao,
    time_nome,
    jogos,
    vitorias,
    empates,
    derrotas,
    gols_marcados,
    gols_sofridos,
    (gols_marcados - gols_sofridos) as saldo_gols,
    pontos,
    ROUND((pontos::numeric / (jogos * 3)) * 100, 1) as aproveitamento_pct,
    ROUND(gols_marcados::numeric / jogos, 2) as media_gols_marcados,
    ROUND(gols_sofridos::numeric / jogos, 2) as media_gols_sofridos
FROM agregado.classificacao
WHERE jogos > 0
ORDER BY pontos DESC, (gols_marcados - gols_sofridos) DESC, gols_marcados DESC;

-- 🎲 8. ANÁLISE DE PADRÕES POR RODADA
SELECT 
    'PADRÕES POR RODADA' as tipo_analise,
    r.numero as rodada,
    COUNT(j.id) as jogos_realizados,
    SUM(j.gols_mandante + j.gols_visitante) as total_gols,
    ROUND(AVG(j.gols_mandante + j.gols_visitante), 2) as media_gols_por_jogo,
    COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END) as vitorias_mandante,
    COUNT(CASE WHEN j.gols_mandante = j.gols_visitante THEN 1 END) as empates,
    COUNT(CASE WHEN j.gols_mandante < j.gols_visitante THEN 1 END) as vitorias_visitante,
    ROUND((COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END)::numeric / COUNT(j.id)) * 100, 1) as pct_vitorias_mandante
FROM dim.rodada r
LEFT JOIN fato.jogos j ON r.numero = j.rodada AND j.gols_mandante IS NOT NULL
WHERE r.numero <= 13
GROUP BY r.numero
ORDER BY r.numero;

-- 🔥 9. JOGADORES MAIS DISCIPLINADOS E INDISCIPLINADOS
SELECT 
    'DISCIPLINA DOS JOGADORES' as tipo_analise,
    j.nome as jogador,
    t.nome as time_atual,
    p.nome as posicao,
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as cartoes_amarelos,
    COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) as cartoes_vermelhos,
    COUNT(CASE WHEN ev.nome IN ('Cartão Amarelo', 'Cartão Vermelho') THEN 1 END) as total_cartoes,
    COUNT(DISTINCT e.jogo_id) as jogos_participou,
    ROUND(COUNT(CASE WHEN ev.nome IN ('Cartão Amarelo', 'Cartão Vermelho') THEN 1 END)::numeric / 
          NULLIF(COUNT(DISTINCT e.jogo_id), 0), 2) as cartoes_por_jogo
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN dim.posicao p ON j.posicao_id = p.id
LEFT JOIN fato.eventos_jogo e ON j.id = e.jogador_id
LEFT JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
LEFT JOIN fato.jogos jo ON e.jogo_id = jo.id AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.id, j.nome, t.nome, p.nome
HAVING COUNT(DISTINCT e.jogo_id) >= 3
ORDER BY total_cartoes DESC, cartoes_por_jogo DESC
LIMIT 15;

-- ⚽ 10. ESTATÍSTICAS AVANÇADAS POR TIME
SELECT 
    'STATS AVANÇADAS' as tipo_analise,
    t.nome as time_nome,
    COUNT(j.id) as jogos,
    -- Gols
    SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_mandante ELSE j.gols_visitante END) as gols_marcados,
    SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_visitante ELSE j.gols_mandante END) as gols_sofridos,
    -- Cartões recebidos
    COALESCE(cartoes.amarelos, 0) as cartoes_amarelos_recebidos,
    COALESCE(cartoes.vermelhos, 0) as cartoes_vermelhos_recebidos,
    -- Médias
    ROUND(AVG(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_mandante ELSE j.gols_visitante END), 2) as media_gols_marcados,
    ROUND(AVG(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_visitante ELSE j.gols_mandante END), 2) as media_gols_sofridos,
    ROUND(COALESCE(cartoes.amarelos, 0)::numeric / COUNT(j.id), 2) as media_amarelos_jogo,
    ROUND(COALESCE(cartoes.vermelhos, 0)::numeric / COUNT(j.id), 2) as media_vermelhos_jogo
FROM dim.time t
JOIN fato.jogos j ON (j.time_mandante_nome = t.nome OR j.time_visitante_nome = t.nome)
LEFT JOIN (
    SELECT 
        jog.time_id,
        COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as amarelos,
        COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) as vermelhos
    FROM fato.eventos_jogo e
    JOIN dim.jogadores jog ON e.jogador_id = jog.id
    JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
    JOIN fato.jogos jo ON e.jogo_id = jo.id
    WHERE jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
    GROUP BY jog.time_id
) cartoes ON t.id = cartoes.time_id
WHERE j.gols_mandante IS NOT NULL AND j.rodada <= 13
GROUP BY t.id, t.nome, cartoes.amarelos, cartoes.vermelhos
ORDER BY (SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_mandante ELSE j.gols_visitante END) - 
          SUM(CASE WHEN j.time_mandante_nome = t.nome THEN j.gols_visitante ELSE j.gols_mandante END)) DESC;

-- ====================================================================
-- 🎯 CONSULTAS RÁPIDAS PARA ANÁLISE ESPECÍFICA
-- ====================================================================

-- Verificar próximo adversário de um time
-- SELECT * FROM fato.jogos WHERE (time_mandante_nome = 'SEU_TIME' OR time_visitante_nome = 'SEU_TIME') AND gols_mandante IS NULL ORDER BY rodada LIMIT 1;

-- Jogadores suspensos por cartões
-- SELECT j.nome, t.nome, COUNT(*) as cartoes_amarelos FROM fato.eventos_jogo e JOIN dim.jogadores j ON e.jogador_id = j.id JOIN dim.time t ON j.time_id = t.id JOIN dim.eventos ev ON e.evento_tipo_id = ev.id WHERE ev.nome = 'Cartão Amarelo' GROUP BY j.id, j.nome, t.nome HAVING COUNT(*) >= 2;

-- Média de gols por estádio
-- SELECT e.nome, COUNT(j.id) as jogos, ROUND(AVG(j.gols_mandante + j.gols_visitante), 2) as media_gols FROM fato.jogos j JOIN dim.estadios e ON j.estadio_id = e.id WHERE j.gols_mandante IS NOT NULL GROUP BY e.nome ORDER BY media_gols DESC;