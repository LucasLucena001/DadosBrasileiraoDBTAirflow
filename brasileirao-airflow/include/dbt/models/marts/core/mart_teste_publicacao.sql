{{ config(materialized='table') }}

-- Mart de teste simples para validar a DAG unificada (run -> test -> publish)
select
  time        as time_nome,
  jogos,
  vitorias,
  empates,
  derrotas,
  gols_pro,
  gols_contra,
  saldo_gols,
  pontos,
  current_timestamp as atualizado_em
from {{ source('agregado', 'classificacao') }}
where jogos > 0
order by pontos desc, saldo_gols desc, gols_pro desc


