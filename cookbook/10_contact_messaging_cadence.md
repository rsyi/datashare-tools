# Contact Messaging Cadence

Understand how frequently each contact is being messaged. Useful for identifying over-messaged contacts, spotting frequency imbalances across channels, and validating that the agent is pacing messages appropriately.

## Per-contact messaging summary

```sql
-- BigQuery
SELECT
  contact_id,
  COUNT(*) AS total_messages,
  COUNT(DISTINCT channel) AS channels_used,
  MIN(message_date) AS first_message_date,
  MAX(message_date) AS last_message_date,
  DATE_DIFF(MAX(message_date), MIN(message_date), DAY) AS active_days_span,
  COUNT(*) / GREATEST(DATE_DIFF(MAX(message_date), MIN(message_date), DAY), 1)
    AS messages_per_day,
  COUNT(*) / GREATEST(DATE_DIFF(MAX(message_date), MIN(message_date), WEEK), 1)
    AS messages_per_week
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY contact_id
ORDER BY total_messages DESC;
```

## Distribution of messaging frequency

```sql
-- BigQuery
WITH contact_freq AS (
  SELECT
    contact_id,
    COUNT(*) / GREATEST(DATE_DIFF(MAX(message_date), MIN(message_date), WEEK), 1)
      AS messages_per_week
  FROM AAMPE_MESSAGE_EVENTS
  WHERE messaging_type = 'automated'
  GROUP BY contact_id
)

SELECT
  CASE
    WHEN messages_per_week < 1 THEN '< 1/week'
    WHEN messages_per_week < 3 THEN '1-3/week'
    WHEN messages_per_week < 7 THEN '3-7/week'
    WHEN messages_per_week < 14 THEN '1-2/day'
    ELSE '2+/day'
  END AS frequency_bucket,
  COUNT(*) AS contacts
FROM contact_freq
GROUP BY frequency_bucket
ORDER BY MIN(messages_per_week);
```

## Per-contact channel mix

```sql
-- BigQuery
SELECT
  contact_id,
  channel,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_reward_delta
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY contact_id, channel
ORDER BY contact_id, messages DESC;
```

## Output

| Column | Description |
|---|---|
| `total_messages` | Total automated messages sent to this contact. |
| `channels_used` | Number of distinct channels used. |
| `active_days_span` | Days between first and last message. |
| `messages_per_day` / `messages_per_week` | Average frequency over the contact's active window. |
| `frequency_bucket` | Categorized frequency for distribution analysis. |

## Dialect variants

### Snowflake

Replace `DATE_DIFF(a, b, DAY)` with `DATEDIFF(day, b, a)` (note: argument order is reversed). Replace `GREATEST` with `GREATEST`.

```sql
DATEDIFF(day, MIN(MESSAGE_DATE), MAX(MESSAGE_DATE)) AS active_days_span,
COUNT(*) / GREATEST(DATEDIFF(day, MIN(MESSAGE_DATE), MAX(MESSAGE_DATE)), 1)
  AS messages_per_day
```

### Databricks

Replace `DATE_DIFF(a, b, DAY)` with `DATEDIFF(a, b)`:

```sql
DATEDIFF(MAX(message_date), MIN(message_date)) AS active_days_span,
COUNT(*) / GREATEST(DATEDIFF(MAX(message_date), MIN(message_date)), 1)
  AS messages_per_day
```
