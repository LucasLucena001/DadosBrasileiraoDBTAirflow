{{ config(materialized='view') }}

/*
    Modelo intermediate que enriquece os jogos com informações das dimensões
    e calcula métricas básicas por partida
*/

WITH jogos_base AS (
    SELECT 
        j.id as jogo_id,
        j.rodada_id,
        
        -- Informações dos times
        j.time_mandante_id,
        j.time_visitante_id,
        j.time_mandante_nome,
        j.time_visitante_nome,
        
        -- Informações do jogo
        j.gols_mandante,
        j.gols_visitante,
        j.publico,
        j.turno,
        j.status,
        
        -- Informações do estádio
        e.nome as estadio_nome,
        e.cidade as estadio_cidade,
        e.estado as estadio_estado,
        e.capacidade as estadio_capacidade,
        
        -- Informações da rodada
        r.data_inicio as rodada_data_inicio,
        r.data_fim as rodada_data_fim,
        
        -- Métricas calculadas
        CASE 
            WHEN j.gols_mandante > j.gols_visitante THEN 'Vitoria_Mandante'
            WHEN j.gols_mandante < j.gols_visitante THEN 'Vitoria_Visitante'
            WHEN j.gols_mandante = j.gols_visitante THEN 'Empate'
            ELSE 'Sem_Resultado'
        END as resultado,
        
        (j.gols_mandante + j.gols_visitante) as total_gols,
        
        CASE 
            WHEN j.publico IS NOT NULL AND e.capacidade IS NOT NULL 
            THEN ROUND((j.publico::numeric / e.capacidade::numeric) * 100, 2)
            ELSE NULL
        END as percentual_ocupacao_estadio,
        
        -- Classificação do jogo por gols
        CASE 
            WHEN (j.gols_mandante + j.gols_visitante) >= 4 THEN 'Alto_Placar'
            WHEN (j.gols_mandante + j.gols_visitante) = 3 THEN 'Medio_Placar'
            WHEN (j.gols_mandante + j.gols_visitante) IN (1,2) THEN 'Baixo_Placar'
            WHEN (j.gols_mandante + j.gols_visitante) = 0 THEN 'Sem_Gols'
            ELSE 'Indefinido'
        END as classificacao_placar
        
    FROM {{ source('fato', 'jogos') }} j
    LEFT JOIN {{ source('dim', 'estadios') }} e ON j.estadio_id = e.id
    LEFT JOIN {{ source('dim', 'rodada') }} r ON j.rodada_id = r.id
)

SELECT * FROM jogos_base