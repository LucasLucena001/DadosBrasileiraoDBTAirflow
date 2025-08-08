{{ config(materialized='table') }}

/*
    Dimensão completa de times com todas as informações enriquecidas
    incluindo técnico, estádio e métricas calculadas
*/

SELECT 
    -- Identificação básica
    t.id as time_id,
    t.nome as time_nome,
    t.sigla,
    t.cidade,
    t.estado,
    t.forca as nivel_forca,
    
    -- Informações do técnico
    tc.nome as tecnico_nome,
    tc.nacionalidade as tecnico_nacionalidade,
    tc.idade as tecnico_idade,
    tc.estilo_jogo as tecnico_estilo,
    
    -- Informações do estádio
    e.nome as estadio_nome,
    e.cidade as estadio_cidade,
    e.estado as estadio_estado,
    e.capacidade as estadio_capacidade,
    
    -- Classificação por força
    CASE 
        WHEN t.forca >= 8 THEN 'Elite'
        WHEN t.forca >= 6 THEN 'Forte'
        WHEN t.forca >= 4 THEN 'Medio'
        WHEN t.forca >= 2 THEN 'Fraco'
        ELSE 'Muito_Fraco'
    END as classificacao_forca,
    
    -- Região do Brasil
    CASE 
        WHEN t.estado IN ('SP', 'RJ', 'MG', 'ES') THEN 'Sudeste'
        WHEN t.estado IN ('RS', 'SC', 'PR') THEN 'Sul'
        WHEN t.estado IN ('GO', 'MT', 'MS', 'DF') THEN 'Centro-Oeste'
        WHEN t.estado IN ('BA', 'SE', 'AL', 'PE', 'PB', 'RN', 'CE', 'PI', 'MA') THEN 'Nordeste'
        WHEN t.estado IN ('AM', 'AC', 'RO', 'RR', 'AP', 'PA', 'TO') THEN 'Norte'
        ELSE 'Indefinido'
    END as regiao_brasil,
    
    -- Metadata
    CURRENT_TIMESTAMP as criado_em,
    'dbt_marts' as fonte

FROM {{ source('dim', 'time') }} t
LEFT JOIN {{ source('dim', 'tecnicos') }} tc ON t.tecnico_id = tc.id
LEFT JOIN {{ source('dim', 'estadios') }} e ON t.estadio_id = e.id