SELECT
    message_date,
    channel,
    message_formula_name,
    messaging_type,
    COUNT(*) AS message_count,
    AVG(reward_delta) AS avg_reward_delta,
    AVG(reward_baseline) AS avg_reward_baseline,
    AVG(message_diversity_score) AS avg_diversity_score

FROM {{ ref('stg_aampe__message_events') }}

GROUP BY
    message_date,
    channel,
    message_formula_name,
    messaging_type
