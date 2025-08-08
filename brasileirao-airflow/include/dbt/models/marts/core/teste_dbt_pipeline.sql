{{ config(materialized='table') }}

select 
  'ok'::text as status,
  now()::timestamp as executed_at


