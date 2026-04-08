{% if target.type == 'snowflake' %}

SELECT
    contact_id,
    'offering' AS label_type,
    elem.value:label_name::STRING AS label_name,
    elem.value:label_id::INT AS label_id,
    elem.value:probability::FLOAT AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_offering', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'value_proposition' AS label_type,
    elem.value:label_name::STRING AS label_name,
    elem.value:label_id::INT AS label_id,
    elem.value:probability::FLOAT AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_value_proposition', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'tone' AS label_type,
    elem.value:label_name::STRING AS label_name,
    elem.value:label_id::INT AS label_id,
    elem.value:probability::FLOAT AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_tone', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'timing' AS label_type,
    elem.value:label_name::STRING AS label_name,
    NULL AS label_id,
    elem.value:probability::FLOAT AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_timeframe', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'channel' AS label_type,
    elem.value:channel_name::STRING AS label_name,
    NULL AS label_id,
    elem.value:probability::FLOAT AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_channel', 'elem') }}

{% else %}

SELECT
    contact_id,
    'offering' AS label_type,
    elem.label_name,
    elem.label_id,
    elem.probability AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_offering', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'value_proposition' AS label_type,
    elem.label_name,
    elem.label_id,
    elem.probability AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_value_proposition', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'tone' AS label_type,
    elem.label_name,
    elem.label_id,
    elem.probability AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_tone', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'timing' AS label_type,
    elem.label_name,
    CAST(NULL AS INT64) AS label_id,
    elem.probability AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_timeframe', 'elem') }}

UNION ALL

SELECT
    contact_id,
    'channel' AS label_type,
    elem.channel_name AS label_name,
    CAST(NULL AS INT64) AS label_id,
    elem.probability AS propensity
FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }},
    {{ unnest_propensities('propensities_channel', 'elem') }}

{% endif %}
