WITH propensity_stats AS (
    SELECT
        contact_id,
        label_type,
        label_name,
        propensity,
        COUNT(*) OVER (PARTITION BY contact_id, label_type) AS num_options,
        MAX(propensity) OVER (PARTITION BY contact_id, label_type) AS max_propensity
    FROM {{ ref('stg_aampe__contact_propensities') }}
),

top_labels AS (
    SELECT
        contact_id,
        label_type,
        label_name,
        propensity,
        num_options,
        1.0 / num_options AS uniform_baseline,
        propensity = max_propensity AS is_top
    FROM propensity_stats
)

SELECT
    contact_id,
    label_type,
    MAX(CASE WHEN is_top THEN label_name END) AS primary_label_name,
    MAX(CASE WHEN is_top THEN propensity END) AS primary_label_propensity,
    MAX(num_options) AS num_options,
    1.0 / MAX(num_options) AS uniform_baseline,
    MAX(CASE WHEN is_top THEN propensity END) > (1.0 / MAX(num_options)) * 1.5
        AS is_dominant
FROM top_labels
GROUP BY contact_id, label_type
