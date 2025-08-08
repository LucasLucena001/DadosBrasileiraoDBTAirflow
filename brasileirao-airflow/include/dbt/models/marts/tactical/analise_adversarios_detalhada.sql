{{ config(materialized='table') }}

/*
    Análise detalhada de adversários com foco em performance dos jogadores
    e características táticas para preparação de jogos
*/

SELECT 
    t.id as time_id,
    t.nome as time_nome,
    
    -- Métricas básicas da classificação
    c.pontos,
    c.jogos,
    c.vitorias,
    c.empates,
    c.derrotas,
    c.gols_pro,
    c.gols_contra,
    c.saldo_gols,
    ROUND((c.pontos::numeric / (c.jogos * 3)) * 100, 1) as aproveitamento_pct,
    
    -- Performance ofensiva
    ROUND(c.gols_pro::numeric / NULLIF(c.jogos, 0), 2) as media_gols_favor,
    ROUND(c.gols_contra::numeric / NULLIF(c.jogos, 0), 2) as media_gols_contra,
    
    -- Estatísticas dos jogadores
    ej.total_jogadores,
    ej.jogadores_goleadores,
    ej.media_nota_elenco,
    ej.total_gols_jogadores,
    ej.total_cartoes_amarelos,
    ej.total_cartoes_vermelhos,
    ej.altura_media_elenco,
    ej.peso_medio_elenco,
    
    -- Performance por posição
    ej.atacantes_goleadores,
    ej.meio_campistas_goleadores,
    ej.defensores_goleadores,
    
    -- Perfil Tático
    CASE 
        WHEN c.gols_pro > c.gols_contra * 1.5 THEN 'Ofensivo'
        WHEN c.gols_contra < c.gols_pro * 0.7 THEN 'Defensivo'
        WHEN c.saldo_gols > 5 THEN 'Equilibrado Positivo'
        WHEN c.saldo_gols < -5 THEN 'Desequilibrado'
        ELSE 'Mediano'
    END as perfil_tatico,
    
    -- Pontos Fortes
    CASE 
        WHEN c.gols_pro > 15 THEN 'Ataque forte'
        WHEN c.gols_contra < 8 THEN 'Defesa sólida'
        WHEN ej.jogadores_goleadores > 5 THEN 'Múltiplas opções ofensivas'
        WHEN ej.media_nota_elenco > 7 THEN 'Elenco de qualidade'
        ELSE 'Time equilibrado'
    END as pontos_fortes,
    
    -- Pontos Fracos
    CASE 
        WHEN c.gols_contra > 20 THEN 'Defesa vulnerável'
        WHEN c.gols_pro < 8 THEN 'Dificuldades ofensivas'
        WHEN ej.total_cartoes_amarelos > 30 THEN 'Time indisciplinado'
        WHEN ej.total_jogadores < 16 THEN 'Elenco limitado'
        ELSE 'Sem pontos fracos evidentes'
    END as pontos_fracos,
    
    -- Recomendações Táticas
    CASE 
        WHEN c.gols_pro > 15 THEN 'Marcação alta, pressão na saída de bola'
        WHEN c.gols_contra > 15 THEN 'Aproveitar contra-ataques rápidos'
        WHEN ej.total_cartoes_amarelos > 30 THEN 'Provocar confrontos para cartões'
        WHEN ej.altura_media_elenco > 180 THEN 'Evitar jogo aéreo, preferir rasteiro'
        ELSE 'Jogo equilibrado, aproveitar erros'
    END as recomendacao_tatica,
    
    -- Jogadores Chave (Top 3 por nota)
    ej.jogador_destaque_1,
    ej.nota_jogador_1,
    ej.jogador_destaque_2,
    ej.nota_jogador_2,
    ej.jogador_destaque_3,
    ej.nota_jogador_3

FROM {{ source('agregado', 'classificacao') }} c
LEFT JOIN {{ source('dim', 'time') }} t ON t.nome = c.time
LEFT JOIN (
    SELECT 
        ej.time_id,
        COUNT(DISTINCT ej.jogador_id) as total_jogadores,
        COUNT(DISTINCT CASE WHEN ej.gols > 0 THEN ej.jogador_id END) as jogadores_goleadores,
        ROUND(AVG(ej.nota_jogo)::numeric, 2) as media_nota_elenco,
        SUM(ej.gols) as total_gols_jogadores,
        SUM(ej.cartoes_amarelos) as total_cartoes_amarelos,
        SUM(ej.cartoes_vermelhos) as total_cartoes_vermelhos,
        
        -- Características físicas do elenco
        ROUND(AVG(CASE WHEN dj."altura_(cm)" IS NOT NULL THEN dj."altura_(cm)"::numeric END), 1) as altura_media_elenco,
        ROUND(AVG(CASE WHEN dj."peso_(kg)" IS NOT NULL THEN dj."peso_(kg)"::numeric END), 1) as peso_medio_elenco,
        
        -- Performance por posição
        COUNT(DISTINCT CASE WHEN ej.gols > 0 AND ej.posicao LIKE '%Atacante%' THEN ej.jogador_id END) as atacantes_goleadores,
        COUNT(DISTINCT CASE WHEN ej.gols > 0 AND ej.posicao LIKE '%Meio%' THEN ej.jogador_id END) as meio_campistas_goleadores,
        COUNT(DISTINCT CASE WHEN ej.gols > 0 AND (ej.posicao LIKE '%Zagueiro%' OR ej.posicao LIKE '%Lateral%') THEN ej.jogador_id END) as defensores_goleadores,
        
        -- Top 3 jogadores por nota
        MAX(CASE WHEN rn.rank_nota = 1 THEN dj.nome END) as jogador_destaque_1,
        MAX(CASE WHEN rn.rank_nota = 1 THEN ej.nota_jogo END) as nota_jogador_1,
        MAX(CASE WHEN rn.rank_nota = 2 THEN dj.nome END) as jogador_destaque_2,
        MAX(CASE WHEN rn.rank_nota = 2 THEN ej.nota_jogo END) as nota_jogador_2,
        MAX(CASE WHEN rn.rank_nota = 3 THEN dj.nome END) as jogador_destaque_3,
        MAX(CASE WHEN rn.rank_nota = 3 THEN ej.nota_jogo END) as nota_jogador_3
        
    FROM {{ source('fato', 'estatisticas_jogador') }} ej
    JOIN {{ source('dim', 'jogadores') }} dj ON ej.jogador_id = dj.id
    LEFT JOIN (
        SELECT 
            ej2.time_id,
            ej2.jogador_id,
            ROW_NUMBER() OVER (PARTITION BY ej2.time_id ORDER BY AVG(ej2.nota_jogo) DESC) as rank_nota
        FROM {{ source('fato', 'estatisticas_jogador') }} ej2
        WHERE ej2.minutos_jogados > 0
        GROUP BY ej2.time_id, ej2.jogador_id
    ) rn ON ej.time_id = rn.time_id AND ej.jogador_id = rn.jogador_id
    WHERE ej.minutos_jogados > 0
    GROUP BY ej.time_id
)
ej ON t.id = ej.time_id
ORDER BY c.pontos DESC, c.saldo_gols DESC