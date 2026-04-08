SELECT
    labels.action_set,
    labels.action_name,
    events.channel,
    COUNT(*) AS message_count,
    AVG(labels.posterior_mean) AS avg_posterior_mean,
    AVG(labels.concentration) AS avg_concentration,
    AVG(events.reward_delta) AS avg_reward_delta,
    SUM(events.reward_delta) AS total_reward_delta

FROM {{ ref('stg_aampe__message_events') }} AS events
INNER JOIN {{ ref('stg_aampe__message_labels') }} AS labels
    ON events.aampe_message_id = labels.aampe_message_id

GROUP BY
    labels.action_set,
    labels.action_name,
    events.channel
