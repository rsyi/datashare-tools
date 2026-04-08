WITH message_events AS (
    SELECT
        aampe_message_id,
        contact_id,
        message_timestamp,
        message_date,
        channel,
        messaging_type,
        message_formula_name,
        reward_delta
    FROM {{ ref('stg_aampe__message_events') }}
),

post_message_events AS (
    SELECT
        me.aampe_message_id,
        ce.event_instance_id,
        ce.event_name,
        ce.event_timestamp,
        {{ dbt.datediff('me.message_timestamp', 'ce.event_timestamp', 'hour') }}
            AS hours_to_event
    FROM message_events AS me
    INNER JOIN {{ source('aampe', 'AAMPE_CONTACT_EVENTS_PARTIAL') }} AS ce
        ON me.contact_id = ce.contact_id
        AND ce.event_timestamp > me.message_timestamp
        AND ce.event_timestamp <= {{ dbt.dateadd('hour', 24, 'me.message_timestamp') }}
),

event_summary AS (
    SELECT
        aampe_message_id,
        COUNT(*) AS events_within_24h,
        COUNT(DISTINCT event_name) AS distinct_event_types,
        MIN(hours_to_event) AS hours_to_first_event
    FROM post_message_events
    GROUP BY aampe_message_id
)

SELECT
    me.aampe_message_id,
    me.contact_id,
    me.message_timestamp,
    me.message_date,
    me.channel,
    me.messaging_type,
    me.message_formula_name,
    me.reward_delta,
    COALESCE(es.events_within_24h, 0) AS events_within_24h,
    COALESCE(es.distinct_event_types, 0) AS distinct_event_types,
    es.hours_to_first_event,
    es.events_within_24h > 0 AS had_post_message_event
FROM message_events AS me
LEFT JOIN event_summary AS es
    ON me.aampe_message_id = es.aampe_message_id
