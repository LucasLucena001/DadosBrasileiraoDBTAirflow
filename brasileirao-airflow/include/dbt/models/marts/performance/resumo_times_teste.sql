{{ config(materialized='table') }}

WITH partidas AS (
  SELECT 
    time_mandante_id   AS time_id,
    time_mandante_nome AS time_nome,
    gols_mandante      AS gols_pro,
    gols_visitante     AS gols_contra,
    CASE 
      WHEN vitoria_mandante = 1 THEN 3
      WHEN empate = 1 THEN 1
      ELSE 0
    END                AS pontos,
    vitoria_mandante   AS vitorias,
    empate             AS empates,
    CASE WHEN vitoria_visitante = 1 THEN 1 ELSE 0 END AS derrotas
  FROM {{ ref('fato_jogos_completo') }}
  WHERE jogo_realizado = 1

  UNION ALL

  SELECT 
    time_visitante_id   AS time_id,
    time_visitante_nome AS time_nome,
    gols_visitante      AS gols_pro,
    gols_mandante       AS gols_contra,
    CASE 
      WHEN vitoria_visitante = 1 THEN 3
      WHEN empate = 1 THEN 1
      ELSE 0
    END                 AS pontos,
    vitoria_visitante   AS vitorias,
    empate              AS empates,
    CASE WHEN vitoria_mandante = 1 THEN 1 ELSE 0 END AS derrotas
  FROM {{ ref('fato_jogos_completo') }}
  WHERE jogo_realizado = 1
)

SELECT 
  time_id,
  time_nome,
  COUNT(*)                                   AS jogos,
  SUM(vitorias)                              AS vitorias,
  SUM(empates)                               AS empates,
  SUM(derrotas)                              AS derrotas,
  SUM(gols_pro)                              AS gols_pro,
  SUM(gols_contra)                           AS gols_contra,
  SUM(gols_pro) - SUM(gols_contra)           AS saldo_gols,
  SUM(pontos)                                AS pontos,
  ROUND((SUM(pontos)::numeric / NULLIF(COUNT(*) * 3, 0)) * 100, 1) AS aproveitamento_pct,
  CURRENT_TIMESTAMP                          AS atualizado_em
FROM partidas
GROUP BY time_id, time_nome
ORDER BY pontos DESC, saldo_gols DESC, gols_pro DESC



