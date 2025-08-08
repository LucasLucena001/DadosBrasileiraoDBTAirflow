{{ config(materialized='view') }}

/*
    Modelo intermediate que consolida a performance dos jogadores
    combinando estatísticas de jogos, eventos e escalações
*/

WITH jogadores_stats AS (
    SELECT 
        -- Identificação
        j.id as jogador_id,
        j.nome as jogador_nome,
        j.idade,
        j.nacionalidade,
        j."altura_(cm)" as altura_cm,
        j."peso_(kg)" as peso_kg,
        
        -- Informações do time e posição
        t.nome as time_nome,
        t.sigla as time_sigla,
        p.nome as posicao_nome,
        p.codigo_fifa as posicao_codigo,
        p.tipo as posicao_tipo,
        
        -- Estatísticas dos jogos (da tabela estatisticas_jogador)
        COUNT(DISTINCT ej.jogo_id) as jogos_participou,
        SUM(CASE WHEN ej.titular = true THEN 1 ELSE 0 END) as jogos_titular,
        SUM(CASE WHEN ej.capitao = true THEN 1 ELSE 0 END) as jogos_capitao,
        SUM(ej.minutos_jogados) as total_minutos,
        ROUND(AVG(ej.minutos_jogados)::numeric, 1) as media_minutos_jogo,
        ROUND(AVG(ej.nota_jogo)::numeric, 2) as media_nota_performance,
        
        -- Contadores de performance por resultado
        SUM(CASE WHEN ej.resultado = 'Vitória' THEN 1 ELSE 0 END) as jogos_vitorias,
        SUM(CASE WHEN ej.resultado = 'Empate' THEN 1 ELSE 0 END) as jogos_empates,
        SUM(CASE WHEN ej.resultado = 'Derrota' THEN 1 ELSE 0 END) as jogos_derrotas,
        
        -- Estatísticas de eventos
        SUM(ev_stats.gols) as total_gols,
        SUM(ev_stats.assistencias) as total_assistencias,
        SUM(ev_stats.cartoes_amarelos) as total_cartoes_amarelos,
        SUM(ev_stats.cartoes_vermelhos) as total_cartoes_vermelhos,
        
        -- Métricas calculadas
        ROUND(
            SUM(ev_stats.gols)::numeric / 
            NULLIF(COUNT(DISTINCT ej.jogo_id), 0), 3
        ) as gols_por_jogo,
        
        ROUND(
            SUM(ev_stats.assistencias)::numeric / 
            NULLIF(COUNT(DISTINCT ej.jogo_id), 0), 3
        ) as assistencias_por_jogo,
        
        ROUND(
            (SUM(ev_stats.cartoes_amarelos) + SUM(ev_stats.cartoes_vermelhos))::numeric / 
            NULLIF(COUNT(DISTINCT ej.jogo_id), 0), 3
        ) as cartoes_por_jogo,
        
        -- Classificação da performance
        CASE 
            WHEN AVG(ej.nota_jogo) >= 8.0 THEN 'Excelente'
            WHEN AVG(ej.nota_jogo) >= 7.0 THEN 'Muito_Bom'
            WHEN AVG(ej.nota_jogo) >= 6.0 THEN 'Bom'
            WHEN AVG(ej.nota_jogo) >= 5.0 THEN 'Regular'
            ELSE 'Abaixo_Esperado'
        END as classificacao_performance,
        
        -- Status disciplinar
        CASE 
            WHEN SUM(ev_stats.cartoes_amarelos) >= 3 THEN 'Suspenso'
            WHEN SUM(ev_stats.cartoes_amarelos) = 2 THEN 'Risco_Suspensao'
            WHEN SUM(ev_stats.cartoes_vermelhos) > 0 THEN 'Cartao_Vermelho'
            ELSE 'Situacao_Normal'
        END as status_disciplinar
        
    FROM {{ source('dim', 'jogadores') }} j
    LEFT JOIN {{ source('dim', 'time') }} t ON j.time_id = t.id
    LEFT JOIN {{ source('dim', 'posicao') }} p ON j.posicao_id = p.id
    LEFT JOIN {{ source('fato', 'estatisticas_jogador') }} ej ON j.id = ej.jogador_id
    LEFT JOIN (
        -- Subquery para agregar eventos por jogador
        SELECT 
            e.jogador_id,
            e.jogo_id,
            SUM(CASE WHEN ev.nome = 'Gol' THEN 1 ELSE 0 END) as gols,
            SUM(CASE WHEN ev.nome = 'Assistência' THEN 1 ELSE 0 END) as assistencias,
            SUM(CASE WHEN ev.nome = 'Cartão Amarelo' THEN 1 ELSE 0 END) as cartoes_amarelos,
            SUM(CASE WHEN ev.nome = 'Cartão Vermelho' THEN 1 ELSE 0 END) as cartoes_vermelhos
        FROM {{ source('fato', 'eventos_jogo') }} e
        LEFT JOIN {{ source('dim', 'eventos') }} ev ON e.evento_tipo_id = ev.id
        GROUP BY e.jogador_id, e.jogo_id
    ) ev_stats ON j.id = ev_stats.jogador_id AND ej.jogo_id = ev_stats.jogo_id
    
    GROUP BY 
        j.id, j.nome, j.idade, j.nacionalidade, j."altura_(cm)", j."peso_(kg)",
        t.nome, t.sigla, p.nome, p.codigo_fifa, p.tipo
)

SELECT * FROM jogadores_stats