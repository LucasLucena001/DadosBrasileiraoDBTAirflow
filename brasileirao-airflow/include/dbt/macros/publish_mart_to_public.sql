{% macro publish_mart_to_public(source_schema='dbt_dev_analytics', target_schema='public') %}

  {% set query %}
    select table_name
    from information_schema.tables
    where table_schema = '{{ source_schema }}'
      and table_type = 'BASE TABLE'
    order by table_name
  {% endset %}

  {% set results = run_query(query) %}

  {% if execute %}
    {% set tables = [] %}
    {% for row in results %}
      {% do tables.append(row[0]) %}
    {% endfor %}

    {% for table_name in tables %}
      {% set sql_swap %}
        begin;
          drop table if exists {{ target_schema }}."__tmp_{{ table_name }}";
          create table {{ target_schema }}."__tmp_{{ table_name }}" as
            select * from {{ source_schema }}."{{ table_name }}";
          drop table if exists {{ target_schema }}."{{ table_name }}";
          alter table {{ target_schema }}."__tmp_{{ table_name }}" rename to "{{ table_name }}";
        commit;
      {% endset %}

      {% do run_query(sql_swap) %}
    {% endfor %}
  {% endif %}

  {{ return('publish complete') }}

{% endmacro %}


