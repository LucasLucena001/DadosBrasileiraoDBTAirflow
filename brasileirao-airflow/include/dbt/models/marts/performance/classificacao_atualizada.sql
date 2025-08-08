{{ config(materialized='table') }}

/*
    Classificação atualizada do campeonato com métricas avançadas
    calculadas dinamicamente a partir dos jogos realizados
*/

WITH estatisticas_times AS (
    SELECT 
        t.time_id,
        t.time_nome,
        t.sigla,
        t.regiao_brasil,
        t.classificacao_forca,
        t.tecnico_nome,
        t.tecnico_estilo,
        
        -- Contadores básicos
        COUNT(j.jogo_id) as jogos,
        SUM(j.vitoria_mandante + j.vitoria_visitante) as vitorias,
        SUM(j.empate) as empates,
        SUM(CASE WHEN j.vitoria_mandante = 0 AND j.vitoria_visitante = 0 AND j.empate = 0 AND j.jogo_realizado = 1 THEN 1 ELSE 0 END) as derrotas,
        
        -- Gols
        SUM(CASE WHEN j.time_mandante_id = t.time_id THEN j.gols_mandante ELSE j.gols_visitante END) as gols_marcados,
        SUM(CASE WHEN j.time_mandante_id = t.time_id THEN j.gols_visitante ELSE j.gols_mandante END) as gols_sofridos,
        
        -- Performance casa vs fora
        COUNT(CASE WHEN j.time_mandante_id = t.time_id THEN 1 END) as jogos_casa,
        COUNT(CASE WHEN j.time_visitante_id = t.time_id THEN 1 END) as jogos_fora,
        SUM(CASE WHEN j.time_mandante_id = t.time_id AND j.vitoria_mandante = 1 THEN 1 ELSE 0 END) as vitorias_casa,
        SUM(CASE WHEN j.time_visitante_id = t.time_id AND j.vitoria_visitante = 1 THEN 1 ELSE 0 END) as vitorias_fora,
        
        -- Análise de gols
        SUM(CASE WHEN j.time_mandante_id = t.time_id AND j.jogo_sem_gols = 1 THEN 1 
                 WHEN j.time_visitante_id = t.time_id AND j.jogo_sem_gols = 1 THEN 1 
                 ELSE 0 END) as jogos_sem_marcar,
        SUM(CASE WHEN j.time_mandante_id = t.time_id AND j.gols_visitante = 0 THEN 1 
                 WHEN j.time_visitante_id = t.time_id AND j.gols_mandante = 0 THEN 1 
                 ELSE 0 END) as jogos_sem_sofrer
        
    FROM {{ ref('dim_times_completo') }} t
    LEFT JOIN {{ ref('fato_jogos_completo') }} j ON (
        j.time_mandante_id = t.time_id OR j.time_visitante_id = t.time_id
    ) AND j.jogo_realizado = 1
    
    GROUP BY t.time_id, t.time_nome, t.sigla, t.regiao_brasil, t.classificacao_forca, t.tecnico_nome, t.tecnico_estilo
),

classificacao_final AS (
    SELECT 
        *,
        
        -- Cálculos básicos
        (gols_marcados - gols_sofridos) as saldo_gols,
        (vitorias * 3 + empates) as pontos,
        
        -- Percentuais
        ROUND((vitorias::numeric / NULLIF(jogos, 0)) * 100, 1) as percentual_vitorias,
        ROUND((((vitorias * 3 + empates))::numeric / NULLIF(jogos * 3, 0)) * 100, 1) as aproveitamento,
        
        -- Médias
        ROUND(gols_marcados::numeric / NULLIF(jogos, 0), 2) as media_gols_marcados,
        ROUND(gols_sofridos::numeric / NULLIF(jogos, 0), 2) as media_gols_sofridos,
        
        -- Performance casa vs fora
        ROUND((vitorias_casa::numeric / NULLIF(jogos_casa, 0)) * 100, 1) as percentual_vitorias_casa,
        ROUND((vitorias_fora::numeric / NULLIF(jogos_fora, 0)) * 100, 1) as percentual_vitorias_fora,
        
        -- Solidez defensiva
        ROUND((jogos_sem_sofrer::numeric / NULLIF(jogos, 0)) * 100, 1) as percentual_jogos_sem_sofrer,
        
        -- Eficiência ofensiva
        ROUND(((jogos - jogos_sem_marcar)::numeric / NULLIF(jogos, 0)) * 100, 1) as percentual_jogos_marcando
        
    FROM estatisticas_times
)

SELECT 
    -- Posição na tabela
    ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_marcados DESC) as posicao,
    
    -- Dados básicos
    time_id,
    time_nome,
    sigla,
    regiao_brasil,
    classificacao_forca,
    tecnico_nome,
    tecnico_estilo,
    
    -- Estatísticas do campeonato
    jogos,
    vitorias,
    empates,
    derrotas,
    gols_marcados,
    gols_sofridos,
    saldo_gols,
    pontos,
    aproveitamento,
    
    -- Médias
    media_gols_marcados,
    media_gols_sofridos,
    
    -- Performance por local
    jogos_casa,
    jogos_fora,
    vitorias_casa,
    vitorias_fora,
    percentual_vitorias_casa,
    percentual_vitorias_fora,
    
    -- Métricas avançadas
    percentual_vitorias,
    percentual_jogos_sem_sofrer,
    percentual_jogos_marcando,
    
    -- Classificações auxiliares
    CASE 
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_marcados DESC) <= 4 THEN 'Libertadores'
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_marcados DESC) <= 6 THEN 'Sul-Americana'
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_marcados DESC) <= 12 THEN 'Meio_Tabela'
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_marcados DESC) <= 16 THEN 'Luta_Contra_Rebaixamento'
        ELSE 'Zona_Rebaixamento'
    END as zona_tabela,
    
    CASE 
        WHEN aproveitamento >= 70 THEN 'Excelente'
        WHEN aproveitamento >= 55 THEN 'Bom'
        WHEN aproveitamento >= 40 THEN 'Regular'
        ELSE 'Ruim'
    END as classificacao_campanha,
    
    -- Metadata
    CURRENT_TIMESTAMP as atualizado_em

FROM classificacao_final
ORDER BY posicao