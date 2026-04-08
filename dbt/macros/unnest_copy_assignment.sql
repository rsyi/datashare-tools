{#
  Macro: unnest_copy_assignment

  Generates a cross-dialect UNNEST / FLATTEN / EXPLODE fragment for the
  copy_assignment array column.

  Parameters:
    column_name  – the array column to unnest (e.g. 'copy_assignment')
    alias        – the alias for the unnested element (e.g. 'label')

  Usage in a FROM clause:
    {{ unnest_copy_assignment('copy_assignment', 'label') }}
#}

{% macro unnest_copy_assignment(column_name, alias) %}

  {% if target.type == 'bigquery' %}
    UNNEST({{ column_name }}) AS {{ alias }}
  {% elif target.type == 'snowflake' %}
    LATERAL FLATTEN(input => {{ column_name }}) AS {{ alias }}
  {% elif target.type == 'databricks' %}
    LATERAL VIEW EXPLODE({{ column_name }}) AS {{ alias }}
  {% endif %}

{% endmacro %}
