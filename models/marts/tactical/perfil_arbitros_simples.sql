{{ config(materialized='table') }}

/*
    Perfil simplificado dos árbitros para preparação tática
*/

SELECT 
    -- Dados básicos
    arbitro_id,
    arbitro_nome,
    categoria,
    estado,
    anos_experiencia,
    especializacao,
    ativo,
    
    -- Estatísticas de jogos
    jogos_dirigidos,
    
    -- Rigor disciplinar
    ROUND(media_amarelos_jogo::numeric, 2) as media_amarelos_jogo,
    ROUND(media_vermelhos_jogo::numeric, 2) as media_vermelhos_jogo,
    ROUND(media_cartoes_total::numeric, 2) as media_cartoes_total,
    total_amarelos,
    total_vermelhos,
    total_cartoes,
    
    -- Controle de jogo
    ROUND(media_faltas_jogo::numeric, 1) as media_faltas_jogo,
    ROUND(media_acrescimo_primeiro::numeric, 1) as media_acrescimo_primeiro,
    ROUND(media_acrescimo_segundo::numeric, 1) as media_acrescimo_segundo,
    
    -- Impacto nos gols
    ROUND(media_gols_jogos::numeric, 2) as media_gols_jogos,
    total_gols_jogos,
    
    -- Vantagem do mandante
    vitorias_mandante,
    empates,
    vitorias_visitante,
    ROUND(percentual_vitorias_mandante::numeric, 1) as percentual_vitorias_mandante,
    
    -- Classificações
    perfil_rigor,
    perfil_controle,
    perfil_gols,
    
    -- Classificação de rigor personalizada
    CASE 
        WHEN media_cartoes_total >= 5.0 THEN 'Muito_Rigoroso'
        WHEN media_cartoes_total >= 3.5 THEN 'Rigoroso'
        WHEN media_cartoes_total >= 2.5 THEN 'Moderado'
        ELSE 'Permissivo'
    END as nivel_rigor,
    
    -- Tendência de resultado
    CASE 
        WHEN percentual_vitorias_mandante >= 60 THEN 'Favorece_Mandante'
        WHEN percentual_vitorias_mandante <= 40 THEN 'Favorece_Visitante'
        ELSE 'Equilibrado'
    END as tendencia_resultado,
    
    -- Impacto ofensivo
    CASE 
        WHEN media_gols_jogos >= 3.0 THEN 'Favorece_Ataques'
        WHEN media_gols_jogos <= 2.0 THEN 'Favorece_Defesas'
        ELSE 'Neutro_Gols'
    END as impacto_ofensivo,
    
    -- Recomendações táticas
    CASE 
        WHEN media_cartoes_total >= 5.0 THEN 'Evitar_confrontos_duros'
        WHEN media_gols_jogos >= 3.0 THEN 'Apostar_no_ataque'
        WHEN percentual_vitorias_mandante >= 60 THEN 'Vantagem_para_mandante'
        WHEN media_faltas_jogo <= 15 THEN 'Jogo_tecnico_favorecido'
        ELSE 'Arbitragem_equilibrada'
    END as recomendacao_tatica,
    
    -- Classificação geral
    CASE 
        WHEN categoria = 'FIFA' AND anos_experiencia >= 15 THEN 'Elite'
        WHEN categoria = 'FIFA' THEN 'Alto_Nivel'
        WHEN anos_experiencia >= 10 THEN 'Experiente'
        ELSE 'Desenvolvimento'
    END as classificacao_geral,
    
    -- Metadata
    CURRENT_TIMESTAMP as atualizado_em
    
FROM {{ ref('int_arbitros_performance') }}
WHERE jogos_dirigidos >= 3  -- Apenas árbitros com dados suficientes
ORDER BY jogos_dirigidos DESC, media_cartoes_total DESC