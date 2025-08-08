{{ config(materialized='table') }}

/*
    Análise simplificada de adversários para preparação tática
*/

WITH analise_times AS (
    SELECT 
        t.id as time_id,
        t.nome as time_nome,
        t.sigla,
        tc.nome as tecnico_nome,
        tc.estilo_jogo as tecnico_estilo,
        
        -- Performance da classificação
        c.pontos,
        c.jogos,
        c.vitorias,
        c.gols_pro as gols_marcados,
        c.gols_contra as gols_sofridos,
        c.saldo_gols,
        
        -- Análise casa vs fora dos jogos
        COUNT(CASE WHEN j.time_mandante_id = t.id THEN 1 END) as jogos_casa,
        COUNT(CASE WHEN j.time_visitante_id = t.id THEN 1 END) as jogos_fora,
        
        AVG(CASE WHEN j.time_mandante_id = t.id THEN j.gols_mandante END) as media_gols_casa,
        AVG(CASE WHEN j.time_visitante_id = t.id THEN j.gols_visitante END) as media_gols_fora,
        
        COUNT(CASE WHEN j.time_mandante_id = t.id AND j.gols_mandante > j.gols_visitante THEN 1 END) as vitorias_casa,
        COUNT(CASE WHEN j.time_visitante_id = t.id AND j.gols_visitante > j.gols_mandante THEN 1 END) as vitorias_fora
        
    FROM {{ source('dim', 'time') }} t
    LEFT JOIN {{ source('dim', 'tecnicos') }} tc ON t.tecnico_id = tc.id
    LEFT JOIN {{ source('agregado', 'classificacao') }} c ON t.nome = c.time
    LEFT JOIN {{ ref('fato_jogos_completo') }} j ON (
        j.time_mandante_id = t.id OR j.time_visitante_id = t.id
    ) AND j.jogo_realizado = 1
    
    GROUP BY t.id, t.nome, t.sigla, tc.nome, tc.estilo_jogo, c.pontos, c.jogos, c.vitorias, c.gols_pro, c.gols_contra, c.saldo_gols
)

SELECT 
    -- Identificação
    time_id,
    time_nome,
    sigla,
    tecnico_nome,
    tecnico_estilo,
    
    -- Performance geral
    pontos,
    jogos,
    vitorias,
    gols_marcados,
    gols_sofridos,
    saldo_gols,
    
    -- Médias
    ROUND(gols_marcados::numeric / NULLIF(jogos, 0), 2) as media_gols_marcados,
    ROUND(gols_sofridos::numeric / NULLIF(jogos, 0), 2) as media_gols_sofridos,
    
    -- Performance casa vs fora
    jogos_casa,
    jogos_fora,
    ROUND(media_gols_casa::numeric, 2) as media_gols_casa,
    ROUND(media_gols_fora::numeric, 2) as media_gols_fora,
    vitorias_casa,
    vitorias_fora,
    
    ROUND((vitorias_casa::numeric / NULLIF(jogos_casa, 0)) * 100, 1) as pct_vitorias_casa,
    ROUND((vitorias_fora::numeric / NULLIF(jogos_fora, 0)) * 100, 1) as pct_vitorias_fora,
    
    -- Análises táticas
    CASE 
        WHEN gols_marcados::numeric / NULLIF(jogos, 0) >= 2.0 THEN 'Ataque_Forte'
        WHEN gols_marcados::numeric / NULLIF(jogos, 0) >= 1.5 THEN 'Ataque_Regular'
        WHEN gols_marcados::numeric / NULLIF(jogos, 0) >= 1.0 THEN 'Ataque_Fraco'
        ELSE 'Ataque_Muito_Fraco'
    END as forca_ofensiva,
    
    CASE 
        WHEN gols_sofridos::numeric / NULLIF(jogos, 0) <= 0.8 THEN 'Defesa_Muito_Forte'
        WHEN gols_sofridos::numeric / NULLIF(jogos, 0) <= 1.2 THEN 'Defesa_Forte'
        WHEN gols_sofridos::numeric / NULLIF(jogos, 0) <= 1.8 THEN 'Defesa_Regular'
        ELSE 'Defesa_Fraca'
    END as solidez_defensiva,
    
    CASE 
        WHEN (vitorias_casa::numeric / NULLIF(jogos_casa, 0)) - (vitorias_fora::numeric / NULLIF(jogos_fora, 0)) >= 0.3 THEN 'Muito_Dependente_Casa'
        WHEN (vitorias_casa::numeric / NULLIF(jogos_casa, 0)) - (vitorias_fora::numeric / NULLIF(jogos_fora, 0)) >= 0.15 THEN 'Dependente_Casa'
        WHEN (vitorias_casa::numeric / NULLIF(jogos_casa, 0)) - (vitorias_fora::numeric / NULLIF(jogos_fora, 0)) >= -0.1 THEN 'Equilibrado'
        ELSE 'Melhor_Fora'
    END as perfil_mandante,
    
    -- Recomendações táticas
    CASE 
        WHEN gols_sofridos::numeric / NULLIF(jogos, 0) > 1.8 THEN 'Apostar_No_Ataque'
        WHEN gols_marcados::numeric / NULLIF(jogos, 0) < 1.0 THEN 'Jogo_Defensivo'
        WHEN (vitorias_casa::numeric / NULLIF(jogos_casa, 0)) - (vitorias_fora::numeric / NULLIF(jogos_fora, 0)) >= 0.3 THEN 'Pressionar_Fora_Casa'
        ELSE 'Jogo_Equilibrado'
    END as recomendacao_tatica,
    
    -- Metadata
    CURRENT_TIMESTAMP as atualizado_em
    
FROM analise_times
WHERE jogos > 0
ORDER BY pontos DESC