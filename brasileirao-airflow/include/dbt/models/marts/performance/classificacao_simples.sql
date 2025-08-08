{{ config(materialized='table') }}

/*
    Classificação simplificada baseada nos dados existentes
*/

SELECT 
    -- Posição na tabela
    ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_pro DESC) as posicao,
    
    -- Dados básicos
    time as time_nome,
    jogos,
    vitorias,
    empates,
    derrotas,
    gols_pro as gols_marcados,
    gols_contra as gols_sofridos,
    saldo_gols,
    pontos,
    
    -- Aproveitamento
    ROUND((pontos::numeric / NULLIF(jogos * 3, 0)) * 100, 1) as aproveitamento_pct,
    
    -- Médias
    ROUND(gols_pro::numeric / NULLIF(jogos, 0), 2) as media_gols_marcados,
    ROUND(gols_contra::numeric / NULLIF(jogos, 0), 2) as media_gols_sofridos,
    
    -- Classificações
    CASE 
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_pro DESC) <= 4 THEN 'Libertadores'
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_pro DESC) <= 6 THEN 'Sul-Americana'
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_pro DESC) <= 12 THEN 'Meio_Tabela'
        WHEN ROW_NUMBER() OVER (ORDER BY pontos DESC, saldo_gols DESC, gols_pro DESC) <= 16 THEN 'Luta_Rebaixamento'
        ELSE 'Zona_Rebaixamento'
    END as zona_tabela,
    
    CASE 
        WHEN (pontos::numeric / NULLIF(jogos * 3, 0)) * 100 >= 70 THEN 'Excelente'
        WHEN (pontos::numeric / NULLIF(jogos * 3, 0)) * 100 >= 55 THEN 'Bom'
        WHEN (pontos::numeric / NULLIF(jogos * 3, 0)) * 100 >= 40 THEN 'Regular'
        ELSE 'Ruim'
    END as classificacao_campanha,
    
    -- Metadata
    CURRENT_TIMESTAMP as atualizado_em

FROM {{ source('agregado', 'classificacao') }}
WHERE jogos > 0
ORDER BY pontos DESC, saldo_gols DESC, gols_pro DESC