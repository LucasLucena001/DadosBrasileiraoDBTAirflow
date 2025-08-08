{{ config(materialized='table') }}

/*
    Ranking completo de jogadores com estatísticas e classificações
    para identificar destaques, artilheiros e performances
*/

WITH rankings AS (
    SELECT 
        -- Dados básicos do jogador
        jogador_id,
        jogador_nome,
        idade,
        nacionalidade,
        altura_cm,
        peso_kg,
        time_nome,
        time_sigla,
        posicao_nome,
        posicao_codigo,
        posicao_tipo,
        
        -- Estatísticas de participação
        jogos_participou,
        jogos_titular,
        jogos_capitao,
        total_minutos,
        media_minutos_jogo,
        media_nota_performance,
        
        -- Resultados
        jogos_vitorias,
        jogos_empates,
        jogos_derrotas,
        
        -- Estatísticas de eventos
        total_gols,
        total_assistencias,
        total_cartoes_amarelos,
        total_cartoes_vermelhos,
        
        -- Médias por jogo
        gols_por_jogo,
        assistencias_por_jogo,
        cartoes_por_jogo,
        
        -- Classificações
        classificacao_performance,
        status_disciplinar,
        
        -- Rankings por posição
        ROW_NUMBER() OVER (ORDER BY total_gols DESC) as ranking_gols_geral,
        ROW_NUMBER() OVER (ORDER BY total_assistencias DESC) as ranking_assistencias_geral,
        ROW_NUMBER() OVER (ORDER BY media_nota_performance DESC) as ranking_performance_geral,
        
        ROW_NUMBER() OVER (PARTITION BY posicao_tipo ORDER BY total_gols DESC) as ranking_gols_posicao,
        ROW_NUMBER() OVER (PARTITION BY posicao_tipo ORDER BY total_assistencias DESC) as ranking_assistencias_posicao,
        ROW_NUMBER() OVER (PARTITION BY posicao_tipo ORDER BY media_nota_performance DESC) as ranking_performance_posicao,
        
        -- Eficiência (apenas para quem jogou pelo menos 5 jogos)
        CASE 
            WHEN jogos_participou >= 5 THEN 
                ROUND((total_gols + total_assistencias)::numeric / jogos_participou, 3)
            ELSE NULL 
        END as eficiencia_ofensiva,
        
        -- Percentual de vitórias
        ROUND((jogos_vitorias::numeric / NULLIF(jogos_participou, 0)) * 100, 1) as percentual_vitorias
        
    FROM {{ ref('int_jogadores_performance') }}
    WHERE jogos_participou > 0  -- Apenas jogadores que participaram de jogos
),

classificacoes_finais AS (
    SELECT 
        *,
        
        -- Classificações especiais
        CASE 
            WHEN ranking_gols_geral <= 10 THEN 'Top_10_Artilheiro'
            WHEN ranking_gols_geral <= 20 THEN 'Top_20_Artilheiro'
            WHEN total_gols >= 5 THEN 'Artilheiro_Destaque'
            WHEN total_gols >= 3 THEN 'Artilheiro_Regular'
            ELSE 'Sem_Destaque_Gols'
        END as categoria_artilheiro,
        
        CASE 
            WHEN ranking_assistencias_geral <= 10 THEN 'Top_10_Assistente'
            WHEN ranking_assistencias_geral <= 20 THEN 'Top_20_Assistente'
            WHEN total_assistencias >= 3 THEN 'Assistente_Destaque'
            ELSE 'Sem_Destaque_Assistencias'
        END as categoria_assistente,
        
        CASE 
            WHEN media_nota_performance >= 8.0 THEN 'Craque'
            WHEN media_nota_performance >= 7.5 THEN 'Destaque'
            WHEN media_nota_performance >= 7.0 THEN 'Bom_Jogador'
            WHEN media_nota_performance >= 6.0 THEN 'Regular'
            ELSE 'Abaixo_Esperado'
        END as categoria_performance,
        
        -- Destaque por posição
        CASE 
            WHEN ranking_gols_posicao = 1 THEN 'Melhor_Artilheiro_Posicao'
            WHEN ranking_assistencias_posicao = 1 THEN 'Melhor_Assistente_Posicao'
            WHEN ranking_performance_posicao = 1 THEN 'Melhor_Performance_Posicao'
            WHEN ranking_performance_posicao <= 3 THEN 'Top_3_Posicao'
            ELSE 'Sem_Destaque_Posicao'
        END as destaque_posicao,
        
        -- Análise disciplinar
        CASE 
            WHEN cartoes_por_jogo >= 0.5 THEN 'Indisciplinado'
            WHEN cartoes_por_jogo >= 0.3 THEN 'Disciplina_Regular'
            WHEN cartoes_por_jogo <= 0.1 THEN 'Muito_Disciplinado'
            ELSE 'Disciplinado'
        END as perfil_disciplinar,
        
        -- Status de titularidade
        CASE 
            WHEN (jogos_titular::numeric / NULLIF(jogos_participou, 0)) >= 0.8 THEN 'Titular_Absoluto'
            WHEN (jogos_titular::numeric / NULLIF(jogos_participou, 0)) >= 0.5 THEN 'Titular_Frequente'
            WHEN (jogos_titular::numeric / NULLIF(jogos_participou, 0)) >= 0.2 THEN 'Reserva_Utilizado'
            ELSE 'Pouco_Utilizado'
        END as status_utilizacao
        
    FROM rankings
)

SELECT 
    -- Identificação
    jogador_id,
    jogador_nome,
    idade,
    nacionalidade,
    altura_cm,
    peso_kg,
    time_nome,
    posicao_nome,
    posicao_tipo,
    
    -- Estatísticas principais
    jogos_participou,
    jogos_titular,
    total_gols,
    total_assistencias,
    media_nota_performance,
    
    -- Rankings
    ranking_gols_geral,
    ranking_assistencias_geral,
    ranking_performance_geral,
    
    -- Eficiência
    gols_por_jogo,
    assistencias_por_jogo,
    eficiencia_ofensiva,
    percentual_vitorias,
    
    -- Classificações
    categoria_artilheiro,
    categoria_assistente,
    categoria_performance,
    destaque_posicao,
    perfil_disciplinar,
    status_utilizacao,
    status_disciplinar,
    
    -- Disciplina
    total_cartoes_amarelos,
    total_cartoes_vermelhos,
    cartoes_por_jogo,
    
    -- Metadata
    CURRENT_TIMESTAMP as atualizado_em
    
FROM classificacoes_finais
ORDER BY ranking_performance_geral