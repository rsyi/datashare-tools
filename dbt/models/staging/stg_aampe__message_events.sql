SELECT
    aampe_message_id,
    provider_message_id,
    contact_id,
    message_timestamp,
    received_timestamp,
    message_timezone,
    message_formula_id,
    message_formula_name,

    {% if target.type == 'snowflake' %}
    message_content:title::STRING AS message_title,
    message_content:body::STRING AS message_body,
    {% else %}
    message_content.title AS message_title,
    message_content.body AS message_body,
    {% endif %}

    message_diversity_score,
    reward_baseline,
    reward_delta,
    channel_assignment_id,
    channel,
    timing_assignment_id,

    {% if target.type == 'snowflake' %}
    timing_label_assigned:label_set::STRING AS timing_label_set,
    timing_label_assigned:label_id::STRING AS timing_label_id,
    timing_label_assigned:label_name::STRING AS timing_label_name,
    timing_label_assigned:score::FLOAT AS timing_score,
    timing_label_assigned:assignment_type::STRING AS timing_assignment_type,
    {% else %}
    timing_label_assigned.label_set AS timing_label_set,
    timing_label_assigned.label_id AS timing_label_id,
    timing_label_assigned.label_name AS timing_label_name,
    timing_label_assigned.score AS timing_score,
    timing_label_assigned.assignment_type AS timing_assignment_type,
    {% endif %}

    trigger_id,
    trigger_name,
    messaging_type,
    copy_assignment_id,
    copy_assignment,
    tags,
    message_to,
    message_from,
    message_date,
    click_action,
    image_url

FROM {{ source('aampe', 'AAMPE_MESSAGE_EVENTS') }}
