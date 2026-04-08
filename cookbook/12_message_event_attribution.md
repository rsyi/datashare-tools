# Message Event Attribution

Attribute contact events back to the message that likely caused them. This uses last-touch attribution with a 24-hour window: for each message, find the first occurrence of each event type that happened within 24 hours of the send.

## Events attributed to each formula

```sql
-- BigQuery
WITH message_events AS (
  SELECT
    me.aampe_message_id,
    me.message_timestamp,
    me.contact_id,
    me.message_formula_name,
    me.channel,
    ce.event_name,
    ce.event_timestamp
  FROM AAMPE_MESSAGE_EVENTS AS me
  LEFT JOIN AAMPE_CONTACT_EVENTS_PARTIAL AS ce
    ON me.contact_id = ce.contact_id
    AND ce.event_timestamp BETWEEN me.message_timestamp
        AND TIMESTAMP_ADD(me.message_timestamp, INTERVAL 1 DAY)
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY me.aampe_message_id, ce.event_name
    ORDER BY ce.event_timestamp
  ) = 1
)

SELECT
  message_formula_name,
  COUNT(DISTINCT aampe_message_id) AS messages,
  COUNT(DISTINCT CASE WHEN event_name IS NOT NULL THEN aampe_message_id END)
    AS messages_with_any_event,
  COUNTIF(event_name IS NOT NULL)
    / COUNT(DISTINCT aampe_message_id) AS event_rate
FROM message_events
GROUP BY message_formula_name
ORDER BY messages DESC;
```

## Breaking out by event type

To see specific event types as columns, pivot the event names. Replace the event names below with the ones in your data:

```sql
-- BigQuery
WITH message_events AS (
  SELECT
    me.aampe_message_id,
    me.message_timestamp,
    me.contact_id,
    me.message_formula_name,
    me.channel,
    ce.event_name,
    ce.event_timestamp
  FROM AAMPE_MESSAGE_EVENTS AS me
  LEFT JOIN AAMPE_CONTACT_EVENTS_PARTIAL AS ce
    ON me.contact_id = ce.contact_id
    AND ce.event_timestamp BETWEEN me.message_timestamp
        AND TIMESTAMP_ADD(me.message_timestamp, INTERVAL 1 DAY)
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY me.aampe_message_id, ce.event_name
    ORDER BY ce.event_timestamp
  ) = 1
)

SELECT
  message_formula_name,
  COUNT(DISTINCT aampe_message_id) AS messages,
  -- Replace these with your event names. Run the discovery query below to find them.
  COUNT(DISTINCT CASE WHEN event_name = 'aampe_email_opened' THEN aampe_message_id END)
    AS opened,
  COUNT(DISTINCT CASE WHEN event_name = 'aampe_email_clicked' THEN aampe_message_id END)
    AS clicked,
  COUNT(DISTINCT CASE WHEN event_name = 'aampe_push_opened' THEN aampe_message_id END)
    AS push_opened
FROM message_events
GROUP BY message_formula_name
ORDER BY messages DESC;
```

## Discovering your event names

Run this first to see which events exist in your data:

```sql
-- BigQuery
SELECT
  event_name,
  COUNT(*) AS occurrences
FROM AAMPE_CONTACT_EVENTS_PARTIAL
GROUP BY event_name
ORDER BY occurrences DESC;
```

Use the results to fill in the CASE WHEN columns above.

## By channel instead of formula

```sql
-- BigQuery
WITH message_events AS (
  SELECT
    me.aampe_message_id,
    me.channel,
    ce.event_name
  FROM AAMPE_MESSAGE_EVENTS AS me
  LEFT JOIN AAMPE_CONTACT_EVENTS_PARTIAL AS ce
    ON me.contact_id = ce.contact_id
    AND ce.event_timestamp BETWEEN me.message_timestamp
        AND TIMESTAMP_ADD(me.message_timestamp, INTERVAL 1 DAY)
  WHERE me.messaging_type = 'automated'
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY me.aampe_message_id, ce.event_name
    ORDER BY ce.event_timestamp
  ) = 1
)

SELECT
  channel,
  COUNT(DISTINCT aampe_message_id) AS messages,
  COUNT(DISTINCT CASE WHEN event_name IS NOT NULL THEN aampe_message_id END)
    AS messages_with_event,
  COUNT(DISTINCT CASE WHEN event_name IS NOT NULL THEN aampe_message_id END)
    * 1.0 / COUNT(DISTINCT aampe_message_id) AS event_rate
FROM message_events
GROUP BY channel
ORDER BY event_rate DESC;
```

## How it works

The CTE joins each message to any contact events that happened within 24 hours. The `QUALIFY ROW_NUMBER()` deduplicates to the first occurrence of each event type per message — so if a contact opened an email three times, it counts once.

The 24-hour window is a practical default. Adjust `INTERVAL 1 DAY` to widen or narrow the attribution window based on your use case.

## Dialect variants

### Snowflake

Replace `TIMESTAMP_ADD(ts, INTERVAL 1 DAY)` with `DATEADD(day, 1, ts)` and `COUNTIF(cond)` with `COUNT_IF(cond)`:

```sql
  LEFT JOIN AAMPE_CONTACT_EVENTS_PARTIAL AS ce
    ON me.CONTACT_ID = ce.CONTACT_ID
    AND ce.EVENT_TIMESTAMP BETWEEN me.MESSAGE_TIMESTAMP
        AND DATEADD(day, 1, me.MESSAGE_TIMESTAMP)
```

Snowflake supports QUALIFY natively — the rest of the query is the same.

### Databricks

Replace `TIMESTAMP_ADD(ts, INTERVAL 1 DAY)` with `ts + INTERVAL 1 DAY`. Replace QUALIFY with a subquery:

```sql
WITH attributed AS (
  SELECT
    me.aampe_message_id,
    me.message_formula_name,
    me.channel,
    ce.event_name,
    ROW_NUMBER() OVER (
      PARTITION BY me.aampe_message_id, ce.event_name
      ORDER BY ce.event_timestamp
    ) AS rn
  FROM AAMPE_MESSAGE_EVENTS AS me
  LEFT JOIN AAMPE_CONTACT_EVENTS_PARTIAL AS ce
    ON me.contact_id = ce.contact_id
    AND ce.event_timestamp BETWEEN me.message_timestamp
        AND me.message_timestamp + INTERVAL 1 DAY
),

message_events AS (
  SELECT * FROM attributed WHERE rn = 1
)

SELECT
  message_formula_name,
  COUNT(DISTINCT aampe_message_id) AS messages,
  COUNT(DISTINCT CASE WHEN event_name IS NOT NULL THEN aampe_message_id END)
    AS messages_with_any_event
FROM message_events
GROUP BY message_formula_name
ORDER BY messages DESC;
```
