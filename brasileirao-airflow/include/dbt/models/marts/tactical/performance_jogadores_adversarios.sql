{{ config(materialized='table') }}

/*
    Performance detalhada dos jogadores por time e posição
    para análise tática de adversários
*/

WITH jogadores_ranking AS (
    SELECT 
        ej.time_id,
        t.nome as time_nome,
        ej.jogador_id,
        dj.nome as jogador_nome,
        ej.posicao as posicao_principal,
        
        -- Estatísticas básicas
        COUNT(*) as jogos_disputados,
        SUM(ej.minutos_jogados) as minutos_totais,
        AVG(ej.minutos_jogados) as media_minutos_jogo,
        COUNT(CASE WHEN ej.titular = true THEN 1 END) as jogos_titular,
        COUNT(CASE WHEN ej.capitao = true THEN 1 END) as jogos_capitao,
        
        -- Performance ofensiva
        SUM(ej.gols) as total_gols,
        AVG(ej.gols) as media_gols_jogo,
        
        -- Disciplina
        SUM(ej.cartoes_amarelos) as total_amarelos,
        SUM(ej.cartoes_vermelhos) as total_vermelhos,
        
        -- Qualidade técnica
        AVG(ej.nota_jogo) as nota_media,
        
        -- Características físicas
        dj."altura_(cm)" as altura_cm,
        dj."peso_(kg)" as peso_kg,
        
        -- Participação em vitórias
        COUNT(CASE WHEN ej.resultado = 'Vitória' THEN 1 END) as jogos_vitoria,
        
        -- Rankings
        ROW_NUMBER() OVER (PARTITION BY ej.time_id ORDER BY AVG(ej.nota_jogo) DESC) as rank_geral_time,
        ROW_NUMBER() OVER (PARTITION BY ej.time_id, ej.posicao ORDER BY AVG(ej.nota_jogo) DESC) as rank_posicao,
        ROW_NUMBER() OVER (PARTITION BY ej.time_id ORDER BY SUM(ej.gols) DESC) as rank_gols_time
        
    FROM {{ source('fato', 'estatisticas_jogador') }} ej
    JOIN {{ source('dim', 'jogadores') }} dj ON ej.jogador_id = dj.id
    JOIN {{ source('dim', 'time') }} t ON ej.time_id = t.id
    WHERE ej.minutos_jogados > 0  -- Apenas jogadores que entraram em campo
    GROUP BY ej.time_id, t.nome, ej.jogador_id, dj.nome, ej.posicao,
             dj."altura_(cm)", dj."peso_(kg)"
    HAVING COUNT(*) >= 2  -- Mínimo de 2 jogos para análise
)

SELECT 
    jr.time_id,
    jr.time_nome,
    jr.jogador_id,
    jr.jogador_nome,
    jr.posicao_principal,
    
    -- Estatísticas de Participação
    jr.jogos_disputados,
    jr.minutos_totais,
    ROUND(jr.media_minutos_jogo::numeric, 1) as media_minutos_jogo,
    jr.jogos_titular,
    jr.jogos_capitao,
    ROUND((jr.jogos_vitoria::numeric / jr.jogos_disputados) * 100, 1) as percentual_vitorias,
    
    -- Performance Ofensiva
    jr.total_gols,
    ROUND(jr.media_gols_jogo::numeric, 2) as media_gols_jogo,
    
    -- Disciplina
    jr.total_amarelos,
    jr.total_vermelhos,
    ROUND((jr.total_amarelos + jr.total_vermelhos * 2)::numeric / jr.jogos_disputados, 2) as media_cartoes_jogo,
    
    -- Qualidade Técnica
    ROUND(jr.nota_media::numeric, 2) as nota_media_sofascore,
    
    -- Características Físicas
    jr.altura_cm,
    jr.peso_kg,
    
    -- Rankings e Importância
    jr.rank_geral_time,
    jr.rank_posicao,
    jr.rank_gols_time,
    
    -- Classificações Táticas
    CASE 
        WHEN jr.rank_geral_time <= 3 THEN 'Jogador Chave'
        WHEN jr.rank_posicao = 1 THEN 'Titular Absoluto'
        WHEN jr.nota_media > 7.5 THEN 'Alto Nível'
        WHEN jr.media_minutos_jogo > 70 THEN 'Peça Importante'
        WHEN jr.jogos_titular::numeric / jr.jogos_disputados > 0.7 THEN 'Titular Regular'
        ELSE 'Reserva/Rotação'
    END as importancia_time,
    
    -- Perfil do Jogador
    CASE 
        WHEN jr.posicao_principal LIKE '%Atacante%' AND jr.total_gols > 2 THEN 'Artilheiro'
        WHEN jr.posicao_principal LIKE '%Zagueiro%' OR jr.posicao_principal LIKE '%Lateral%' THEN 'Defensivo'
        WHEN jr.posicao_principal LIKE '%Meio%' THEN 'Meio-Campo'
        WHEN jr.posicao_principal = 'Goleiro' THEN 'Goleiro'
        WHEN jr.nota_media > 7.5 THEN 'Jogador Técnico'
        ELSE 'Jogador Comum'
    END as perfil_jogador,
    
    -- Pontos de Atenção para Adversários
    CASE 
        WHEN jr.total_gols > 3 THEN 'ATENÇÃO: Principal artilheiro'
        WHEN jr.nota_media > 8 THEN 'ATENÇÃO: Jogador de alta qualidade'
        WHEN (jr.total_amarelos + jr.total_vermelhos * 2)::numeric / jr.jogos_disputados > 0.5 THEN 'OPORTUNIDADE: Jogador nervoso'
        WHEN jr.altura_cm > 190 AND jr.posicao_principal LIKE '%Zagueiro%' THEN 'ATENÇÃO: Forte no jogo aéreo'
        WHEN jr.jogos_capitao > 0 THEN 'ATENÇÃO: Liderança em campo'
        WHEN jr.rank_geral_time = 1 THEN 'ATENÇÃO: Melhor jogador do time'
        ELSE 'Jogador comum'
    END as alerta_tatico,
    
    -- Sugestões de Marcação
    CASE 
        WHEN jr.total_gols > 3 THEN 'Marcação individual constante'
        WHEN jr.altura_cm > 185 AND jr.posicao_principal LIKE '%Zagueiro%' THEN 'Evitar cruzamentos na área'
        WHEN (jr.total_amarelos + jr.total_vermelhos * 2)::numeric / jr.jogos_disputados > 0.5 THEN 'Provocar para cartões'
        WHEN jr.nota_media > 8 THEN 'Pressão constante, não dar espaço'
        WHEN jr.rank_geral_time <= 3 THEN 'Marcação especial - jogador chave'
        ELSE 'Marcação normal'
    END as sugestao_marcacao,
    
    -- Status do Jogador
    CASE 
        WHEN jr.jogos_capitao > jr.jogos_disputados * 0.5 THEN 'Capitão'
        WHEN jr.jogos_titular::numeric / jr.jogos_disputados > 0.8 THEN 'Titular Indiscutível'
        WHEN jr.jogos_titular::numeric / jr.jogos_disputados > 0.5 THEN 'Titular'
        ELSE 'Reserva'
    END as status_time
    
FROM jogadores_ranking jr
ORDER BY jr.time_nome, jr.rank_geral_time