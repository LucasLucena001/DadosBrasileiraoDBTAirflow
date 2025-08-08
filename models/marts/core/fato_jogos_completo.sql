{{ config(materialized='table') }}

/*
    Fato central dos jogos com todas as informações relevantes
    para análises táticas e estatísticas
*/

WITH jogos_enriquecidos AS (
    SELECT 
        -- Dados do intermediate model
        j.*,
        
        -- Informações de arbitragem corrigidas
        ar.nome as arbitro_nome_real,
        ar.categoria as arbitro_categoria,
        a.cartoes_amarelos_total,
        a.cartoes_vermelhos_total,
        (a.cartoes_amarelos_total + a.cartoes_vermelhos_total) as total_cartoes_jogo,
        
        -- ROW_NUMBER para identificar rodadas
        ROW_NUMBER() OVER (ORDER BY j.rodada_data_inicio) as numero_rodada,
        
        -- Corrigir percentual de ocupação (valores impossíveis = NULL)
        CASE 
            WHEN j.publico IS NOT NULL AND j.estadio_capacidade IS NOT NULL AND j.publico <= j.estadio_capacidade * 1.1
            THEN ROUND((j.publico::numeric / j.estadio_capacidade::numeric) * 100, 2)
            ELSE NULL  -- Dados inconsistentes
        END as percentual_ocupacao_corrigido
        
    FROM {{ ref('int_jogos_enriquecidos') }} j
    LEFT JOIN {{ source('fato', 'arbitragem') }} a ON j.jogo_id = a.jogo_id
    LEFT JOIN {{ source('dim', 'arbitros') }} ar ON a.arbitro_principal_id = ar.id
)

SELECT 
    -- Identificadores
    jogo_id,
    numero_rodada,
    rodada_id,
    turno,
    
    -- Times
    time_mandante_id,
    time_visitante_id,
    time_mandante_nome,
    time_visitante_nome,
    
    -- Resultado
    gols_mandante,
    gols_visitante,
    total_gols,
    resultado,
    classificacao_placar,
    
    -- Local
    estadio_nome,
    estadio_cidade,
    estadio_estado,
    estadio_capacidade,
    publico,
    percentual_ocupacao_corrigido as percentual_ocupacao_estadio,
    
    -- Arbitragem corrigida
    arbitro_nome_real as arbitro_nome,
    arbitro_categoria,
    cartoes_amarelos_total,
    cartoes_vermelhos_total,
    total_cartoes_jogo,
    
    -- Flags de qualidade dos dados
    CASE 
        WHEN publico > estadio_capacidade * 1.1 THEN 1 
        ELSE 0 
    END as publico_inconsistente,
    
    -- Datas
    rodada_data_inicio,
    rodada_data_fim,
    
    -- Status
    status,
    
    -- Flags úteis para análise
    CASE WHEN gols_mandante IS NOT NULL THEN 1 ELSE 0 END as jogo_realizado,
    CASE WHEN resultado = 'Vitoria_Mandante' THEN 1 ELSE 0 END as vitoria_mandante,
    CASE WHEN resultado = 'Vitoria_Visitante' THEN 1 ELSE 0 END as vitoria_visitante,
    CASE WHEN resultado = 'Empate' THEN 1 ELSE 0 END as empate,
    CASE WHEN total_gols = 0 THEN 1 ELSE 0 END as jogo_sem_gols,
    CASE WHEN total_gols >= 4 THEN 1 ELSE 0 END as jogo_muitos_gols,
    
    -- Metadata
    CURRENT_TIMESTAMP as criado_em

FROM jogos_enriquecidos