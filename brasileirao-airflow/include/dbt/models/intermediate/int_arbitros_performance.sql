{{ config(materialized='view') }}

/*
    Modelo intermediate que analisa a performance e padrões dos árbitros
    baseado em todos os jogos que dirigiram
*/

WITH arbitros_stats AS (
    SELECT 
        -- Identificação do árbitro
        ar.id as arbitro_id,
        ar.nome as arbitro_nome,
        ar.categoria,
        ar.estado,
        ar.anos_experiencia,
        ar.especializacao,
        ar.ativo,
        
        -- Estatísticas dos jogos dirigidos
        COUNT(a.jogo_id) as jogos_dirigidos,
        
        -- Médias de cartões
        ROUND(AVG(a.cartoes_amarelos_total)::numeric, 2) as media_amarelos_jogo,
        ROUND(AVG(a.cartoes_vermelhos_total)::numeric, 2) as media_vermelhos_jogo,
        ROUND(AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total)::numeric, 2) as media_cartoes_total,
        
        -- Totais de cartões
        SUM(a.cartoes_amarelos_total) as total_amarelos,
        SUM(a.cartoes_vermelhos_total) as total_vermelhos,
        SUM(a.cartoes_amarelos_total + a.cartoes_vermelhos_total) as total_cartoes,
        
        -- Estatísticas de faltas e tempo
        ROUND(AVG(a.faltas_total)::numeric, 1) as media_faltas_jogo,
        ROUND(AVG(a.tempo_adicional_primeiro)::numeric, 1) as media_acrescimo_primeiro,
        ROUND(AVG(a.tempo_adicional_segundo)::numeric, 1) as media_acrescimo_segundo,
        
        -- Estatísticas dos jogos (gols e resultados)
        ROUND(AVG(j.gols_mandante + j.gols_visitante)::numeric, 2) as media_gols_jogos,
        SUM(j.gols_mandante + j.gols_visitante) as total_gols_jogos,
        
        -- Análise de vantagem do mandante
        COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END) as vitorias_mandante,
        COUNT(CASE WHEN j.gols_mandante = j.gols_visitante THEN 1 END) as empates,
        COUNT(CASE WHEN j.gols_mandante < j.gols_visitante THEN 1 END) as vitorias_visitante,
        
        ROUND(
            (COUNT(CASE WHEN j.gols_mandante > j.gols_visitante THEN 1 END)::numeric / 
             NULLIF(COUNT(a.jogo_id), 0)) * 100, 1
        ) as percentual_vitorias_mandante,
        
        -- Análise de público
        ROUND(AVG(j.publico)::numeric, 0) as media_publico,
        
        -- Classificação de rigor
        CASE 
            WHEN AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total) >= 6.0 THEN 'Muito_Rigoroso'
            WHEN AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total) >= 4.0 THEN 'Rigoroso'
            WHEN AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total) >= 2.5 THEN 'Moderado'
            WHEN AVG(a.cartoes_amarelos_total + a.cartoes_vermelhos_total) >= 1.5 THEN 'Permissivo'
            ELSE 'Muito_Permissivo'
        END as perfil_rigor,
        
        -- Classificação de controle de jogo
        CASE 
            WHEN AVG(a.faltas_total) >= 25 THEN 'Jogo_Muito_Disputado'
            WHEN AVG(a.faltas_total) >= 20 THEN 'Jogo_Disputado'
            WHEN AVG(a.faltas_total) >= 15 THEN 'Jogo_Normal'
            ELSE 'Jogo_Limpo'
        END as perfil_controle,
        
        -- Análise de produtividade ofensiva
        CASE 
            WHEN AVG(j.gols_mandante + j.gols_visitante) >= 3.0 THEN 'Alto_Placar'
            WHEN AVG(j.gols_mandante + j.gols_visitante) >= 2.0 THEN 'Placar_Normal'
            ELSE 'Baixo_Placar'
        END as perfil_gols
        
    FROM {{ source('dim', 'arbitros') }} ar
    LEFT JOIN {{ source('fato', 'arbitragem') }} a ON ar.id = a.arbitro_principal_id
    LEFT JOIN {{ source('fato', 'jogos') }} j ON a.jogo_id = j.id
    WHERE j.gols_mandante IS NOT NULL  -- Apenas jogos realizados
    
    GROUP BY 
        ar.id, ar.nome, ar.categoria, ar.estado, ar.anos_experiencia, 
        ar.especializacao, ar.ativo
    
    HAVING COUNT(a.jogo_id) > 0  -- Apenas árbitros que dirigiram jogos
)

SELECT * FROM arbitros_stats