{#
  Macro: unnest_propensities

  Generates a cross-dialect UNNEST / FLATTEN / EXPLODE fragment for
  propensity array columns on AAMPE_CONTACT_PROFILES.

  Parameters:
    column_name  – the array column to unnest (e.g. 'propensities_offering')
    alias        – the alias for the unnested element (e.g. 'elem')

  Usage in a FROM clause:
    {{ unnest_propensities('propensities_offering', 'elem') }}
#}

{% macro unnest_propensities(column_name, alias) %}

  {% if target.type == 'bigquery' %}
    UNNEST({{ column_name }}) AS {{ alias }}
  {% elif target.type == 'snowflake' %}
    LATERAL FLATTEN(input => {{ column_name }}) AS {{ alias }}
  {% elif target.type == 'databricks' %}
    LATERAL VIEW EXPLODE({{ column_name }}) AS {{ alias }}
  {% endif %}

{% endmacro %}
