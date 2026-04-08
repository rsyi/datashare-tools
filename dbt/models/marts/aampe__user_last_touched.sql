WITH message_summary AS (
    SELECT
        contact_id,
        MAX(message_timestamp) AS last_message_timestamp,
        COUNT(*) AS message_count
    FROM {{ ref('stg_aampe__message_events') }}
    GROUP BY contact_id
),

last_message_detail AS (
    SELECT
        contact_id,
        channel AS last_message_channel,
        ROW_NUMBER() OVER (
            PARTITION BY contact_id
            ORDER BY message_timestamp DESC
        ) AS rn
    FROM {{ ref('stg_aampe__message_events') }}
),

event_summary AS (
    SELECT
        contact_id,
        MAX(event_timestamp) AS last_event_timestamp,
        COUNT(*) AS event_count
    FROM {{ source('aampe', 'AAMPE_CONTACT_EVENTS_PARTIAL') }}
    GROUP BY contact_id
),

last_event_detail AS (
    SELECT
        contact_id,
        event_name AS last_event_name,
        ROW_NUMBER() OVER (
            PARTITION BY contact_id
            ORDER BY event_timestamp DESC
        ) AS rn
    FROM {{ source('aampe', 'AAMPE_CONTACT_EVENTS_PARTIAL') }}
)

SELECT
    COALESCE(ms.contact_id, es.contact_id) AS contact_id,
    ms.last_message_timestamp,
    lmd.last_message_channel,
    es.last_event_timestamp,
    led.last_event_name,
    COALESCE(ms.message_count, 0) AS message_count,
    COALESCE(es.event_count, 0) AS event_count

FROM message_summary AS ms
FULL OUTER JOIN event_summary AS es
    ON ms.contact_id = es.contact_id
LEFT JOIN last_message_detail AS lmd
    ON ms.contact_id = lmd.contact_id
    AND lmd.rn = 1
LEFT JOIN last_event_detail AS led
    ON es.contact_id = led.contact_id
    AND led.rn = 1
