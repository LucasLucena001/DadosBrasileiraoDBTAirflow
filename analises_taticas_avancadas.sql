-- ===============================================================
-- 🧠 ANÁLISES TÁTICAS AVANÇADAS - SISTEMA PROFISSIONAL
-- ===============================================================

-- 🎯 1. ANÁLISE DE ADVERSÁRIO COMPLETA
-- Substitua 'Flamengo' pelo time que você vai enfrentar
WITH adversario_stats AS (
    SELECT 
        -- Dados gerais
        COUNT(j.id) as jogos_total,
        SUM(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_mandante ELSE j.gols_visitante END) as gols_marcados,
        SUM(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_visitante ELSE j.gols_mandante END) as gols_sofridos,
        
        -- Performance casa/fora
        COUNT(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN 1 END) as jogos_casa,
        COUNT(CASE WHEN j.time_visitante_nome = 'Flamengo' THEN 1 END) as jogos_fora,
        AVG(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_mandante ELSE NULL END) as media_gols_casa,
        AVG(CASE WHEN j.time_visitante_nome = 'Flamengo' THEN j.gols_visitante ELSE NULL END) as media_gols_fora,
        
        -- Disciplina
        COALESCE(disciplina.total_amarelos, 0) as cartoes_amarelos,
        COALESCE(disciplina.total_vermelhos, 0) as cartoes_vermelhos
    FROM fato.jogos j
    LEFT JOIN (
        SELECT 
            jog.time_id,
            COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as total_amarelos,
            COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) as total_vermelhos
        FROM fato.eventos_jogo e
        JOIN dim.jogadores jog ON e.jogador_id = jog.id
        JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
        JOIN fato.jogos jo ON e.jogo_id = jo.id
        JOIN dim.time t ON jog.time_id = t.id
        WHERE t.nome = 'Flamengo' AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
        GROUP BY jog.time_id
    ) disciplina ON TRUE
    WHERE (j.time_mandante_nome = 'Flamengo' OR j.time_visitante_nome = 'Flamengo')
      AND j.gols_mandante IS NOT NULL AND j.rodada <= 13
)
SELECT 
    'RELATÓRIO TÁTICO - FLAMENGO' as "=== ANÁLISE ===",
    jogos_total as "Jogos Disputados",
    ROUND(gols_marcados::numeric / jogos_total, 2) as "Média Gols/Jogo",
    ROUND(gols_sofridos::numeric / jogos_total, 2) as "Média Gols Sofridos",
    ROUND(media_gols_casa, 2) as "Força Ofensiva Casa",
    ROUND(media_gols_fora, 2) as "Força Ofensiva Fora",
    ROUND(cartoes_amarelos::numeric / jogos_total, 2) as "Amarelos/Jogo",
    ROUND(cartoes_vermelhos::numeric / jogos_total, 2) as "Vermelhos/Jogo"
FROM adversario_stats;

-- 🔥 2. ARTILHEIROS E ASSISTÊNCIAS DO ADVERSÁRIO
SELECT 
    'PRINCIPAIS ATACANTES' as "=== ANÁLISE ===",
    j.nome as "Jogador",
    p.nome as "Posição",
    COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END) as "Gols",
    COUNT(CASE WHEN ev.nome = 'Assistência' THEN 1 END) as "Assistências",
    COUNT(DISTINCT e.jogo_id) as "Jogos",
    ROUND(COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END)::numeric / 
          NULLIF(COUNT(DISTINCT e.jogo_id), 0), 2) as "Gols/Jogo"
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN dim.posicao p ON j.posicao_id = p.id
JOIN fato.eventos_jogo e ON j.id = e.jogador_id
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE t.nome = 'Flamengo' -- Substitua pelo adversário
  AND ev.nome IN ('Gol', 'Assistência')
  AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
GROUP BY j.nome, p.nome
HAVING COUNT(CASE WHEN ev.nome = 'Gol' THEN 1 END) > 0
ORDER BY "Gols" DESC, "Assistências" DESC;

-- ⚠️ 3. JOGADORES SUSPENSOS E EM RISCO
SELECT 
    'SITUAÇÃO DISCIPLINAR' as "=== ANÁLISE ===",
    j.nome as "Jogador",
    p.nome as "Posição",
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) as "Amarelos",
    COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) as "Vermelhos",
    CASE 
        WHEN COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) >= 3 THEN '🔴 SUSPENSO'
        WHEN COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 END) = 2 THEN '⚠️ RISCO'
        WHEN COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 END) > 0 THEN '🔴 VERMELHO'
        ELSE '✅ OK'
    END as "Status"
FROM dim.jogadores j
JOIN dim.time t ON j.time_id = t.id
JOIN dim.posicao p ON j.posicao_id = p.id
LEFT JOIN fato.eventos_jogo e ON j.id = e.jogador_id
LEFT JOIN dim.eventos ev ON e.evento_tipo_id = ev.id AND ev.nome IN ('Cartão Amarelo', 'Cartão Vermelho')
LEFT JOIN fato.jogos jo ON e.jogo_id = jo.id AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
WHERE t.nome = 'Flamengo' -- Substitua pelo adversário
GROUP BY j.nome, p.nome
HAVING COUNT(CASE WHEN ev.nome IN ('Cartão Amarelo', 'Cartão Vermelho') THEN 1 END) > 0
ORDER BY "Amarelos" DESC, "Vermelhos" DESC;

-- 📊 4. PADRÃO DE JOGO POR PERÍODO (1º vs 2º TEMPO)
-- Assumindo que eventos antes dos 45min são 1º tempo
SELECT 
    'ANÁLISE POR TEMPO' as "=== ANÁLISE ===",
    'Primeiro Tempo' as "Período",
    COUNT(CASE WHEN ev.nome = 'Gol' AND e.minuto <= 45 THEN 1 END) as "Gols",
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' AND e.minuto <= 45 THEN 1 END) as "Amarelos",
    COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' AND e.minuto <= 45 THEN 1 END) as "Vermelhos"
FROM fato.eventos_jogo e
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN dim.jogadores j ON e.jogador_id = j.id
JOIN dim.time t ON j.time_id = t.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE t.nome = 'Flamengo' -- Substitua pelo adversário
  AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
  AND ev.nome IN ('Gol', 'Cartão Amarelo', 'Cartão Vermelho')

UNION ALL

SELECT 
    'ANÁLISE POR TEMPO' as "=== ANÁLISE ===",
    'Segundo Tempo' as "Período",
    COUNT(CASE WHEN ev.nome = 'Gol' AND e.minuto > 45 THEN 1 END) as "Gols",
    COUNT(CASE WHEN ev.nome = 'Cartão Amarelo' AND e.minuto > 45 THEN 1 END) as "Amarelos",
    COUNT(CASE WHEN ev.nome = 'Cartão Vermelho' AND e.minuto > 45 THEN 1 END) as "Vermelhos"
FROM fato.eventos_jogo e
JOIN dim.eventos ev ON e.evento_tipo_id = ev.id
JOIN dim.jogadores j ON e.jogador_id = j.id
JOIN dim.time t ON j.time_id = t.id
JOIN fato.jogos jo ON e.jogo_id = jo.id
WHERE t.nome = 'Flamengo' -- Substitua pelo adversário
  AND jo.rodada <= 13 AND jo.gols_mandante IS NOT NULL
  AND ev.nome IN ('Gol', 'Cartão Amarelo', 'Cartão Vermelho');

-- 🏟️ 5. PERFORMANCE POR ESTÁDIO DO ADVERSÁRIO
SELECT 
    'PERFORMANCE POR ESTÁDIO' as "=== ANÁLISE ===",
    e.nome as "Estádio",
    COUNT(j.id) as "Jogos",
    AVG(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_mandante ELSE j.gols_visitante END) as "Média Gols",
    COUNT(CASE WHEN (j.time_mandante_nome = 'Flamengo' AND j.gols_mandante > j.gols_visitante) OR
                    (j.time_visitante_nome = 'Flamengo' AND j.gols_visitante > j.gols_mandante) 
              THEN 1 END) as "Vitórias",
    ROUND((COUNT(CASE WHEN (j.time_mandante_nome = 'Flamengo' AND j.gols_mandante > j.gols_visitante) OR
                           (j.time_visitante_nome = 'Flamengo' AND j.gols_visitante > j.gols_mandante) 
                      THEN 1 END)::numeric / COUNT(j.id)) * 100, 1) as "% Vitórias"
FROM fato.jogos j
JOIN dim.estadios e ON j.estadio_id = e.id
WHERE (j.time_mandante_nome = 'Flamengo' OR j.time_visitante_nome = 'Flamengo')
  AND j.gols_mandante IS NOT NULL AND j.rodada <= 13
GROUP BY e.nome
ORDER BY "% Vitórias" DESC;

-- ⚖️ 6. HISTÓRICO COM ÁRBITROS ESPECÍFICOS
SELECT 
    'HISTÓRICO COM ÁRBITROS' as "=== ANÁLISE ===",
    ar.nome as "Árbitro",
    COUNT(j.id) as "Jogos",
    AVG(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_mandante ELSE j.gols_visitante END) as "Média Gols",
    AVG(a.cartoes_amarelos_total) as "Média Amarelos",
    AVG(a.cartoes_vermelhos_total) as "Média Vermelhos",
    COUNT(CASE WHEN (j.time_mandante_nome = 'Flamengo' AND j.gols_mandante > j.gols_visitante) OR
                    (j.time_visitante_nome = 'Flamengo' AND j.gols_visitante > j.gols_mandante) 
              THEN 1 END) as "Vitórias"
FROM fato.jogos j
JOIN fato.arbitragem a ON j.id = a.jogo_id
JOIN dim.arbitros ar ON a.arbitro_principal_id = ar.id
WHERE (j.time_mandante_nome = 'Flamengo' OR j.time_visitante_nome = 'Flamengo')
  AND j.gols_mandante IS NOT NULL AND j.rodada <= 13
GROUP BY ar.nome
HAVING COUNT(j.id) >= 2
ORDER BY "Vitórias" DESC, "Média Gols" DESC;

-- 🎲 7. SEQUÊNCIAS E MOMENTUM
WITH sequencias AS (
    SELECT 
        j.rodada,
        j.time_mandante_nome,
        j.time_visitante_nome,
        j.gols_mandante,
        j.gols_visitante,
        CASE 
            WHEN (j.time_mandante_nome = 'Flamengo' AND j.gols_mandante > j.gols_visitante) OR
                 (j.time_visitante_nome = 'Flamengo' AND j.gols_visitante > j.gols_mandante) THEN 'V'
            WHEN j.gols_mandante = j.gols_visitante THEN 'E'
            ELSE 'D'
        END as resultado
    FROM fato.jogos j
    WHERE (j.time_mandante_nome = 'Flamengo' OR j.time_visitante_nome = 'Flamengo')
      AND j.gols_mandante IS NOT NULL AND j.rodada <= 13
    ORDER BY j.rodada
)
SELECT 
    'ÚLTIMOS 5 JOGOS' as "=== ANÁLISE ===",
    rodada as "Rodada",
    CASE 
        WHEN time_mandante_nome = 'Flamengo' THEN time_mandante_nome || ' ' || gols_mandante || ' x ' || gols_visitante || ' ' || time_visitante_nome
        ELSE time_mandante_nome || ' ' || gols_mandante || ' x ' || gols_visitante || ' ' || time_visitante_nome
    END as "Jogo",
    resultado as "Resultado"
FROM sequencias
ORDER BY rodada DESC
LIMIT 5;

-- 🔍 8. ANÁLISE DE PONTOS FRACOS
SELECT 
    'PONTOS FRACOS DETECTADOS' as "=== ANÁLISE ===",
    'Defesa' as "Aspecto",
    CASE 
        WHEN AVG(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_visitante ELSE j.gols_mandante END) > 1.5 
        THEN '⚠️ VULNERÁVEL (>1.5 gols/jogo)'
        WHEN AVG(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_visitante ELSE j.gols_mandante END) > 1.0
        THEN '⚠️ REGULAR (1-1.5 gols/jogo)'
        ELSE '✅ SÓLIDA (<1 gol/jogo)'
    END as "Avaliação",
    ROUND(AVG(CASE WHEN j.time_mandante_nome = 'Flamengo' THEN j.gols_visitante ELSE j.gols_mandante END), 2) as "Média Sofrida"
FROM fato.jogos j
WHERE (j.time_mandante_nome = 'Flamengo' OR j.time_visitante_nome = 'Flamengo')
  AND j.gols_mandante IS NOT NULL AND j.rodada <= 13

UNION ALL

SELECT 
    'PONTOS FRACOS DETECTADOS' as "=== ANÁLISE ===",
    'Disciplina' as "Aspecto",
    CASE 
        WHEN disciplina.media_cartoes > 3.0 THEN '🔴 INDISCIPLINADO (>3 cartões/jogo)'
        WHEN disciplina.media_cartoes > 2.0 THEN '⚠️ REGULAR (2-3 cartões/jogo)'
        ELSE '✅ DISCIPLINADO (<2 cartões/jogo)'
    END as "Avaliação",
    disciplina.media_cartoes as "Média Cartões"
FROM (
    SELECT 
        AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total) as media_cartoes
    FROM fato.jogos j
    JOIN fato.arbitragem a ON j.id = a.jogo_id
    WHERE (j.time_mandante_nome = 'Flamengo' OR j.time_visitante_nome = 'Flamengo')
      AND j.gols_mandante IS NOT NULL AND j.rodada <= 13
) disciplina;