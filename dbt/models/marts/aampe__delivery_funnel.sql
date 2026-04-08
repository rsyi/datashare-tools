SELECT
    att.aampe_message_id,
    att.contact_id,
    att.message_timestamp AS attempt_timestamp,
    att.message_date,
    att.channel,
    att.message_formula_name,
    att.delivery_status,
    att.delivery_status = 'Delivered' AS is_delivered,
    evt.message_timestamp AS delivered_timestamp,
    evt.reward_baseline,
    evt.reward_delta,
    evt.messaging_type,
    evt.message_diversity_score
FROM {{ source('aampe', 'AAMPE_MESSAGE_ATTEMPTS') }} AS att
LEFT JOIN {{ ref('stg_aampe__message_events') }} AS evt
    ON att.aampe_message_id = evt.aampe_message_id
