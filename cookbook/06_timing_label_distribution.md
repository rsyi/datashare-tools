# Timing Label Distribution

Understand when the agent chooses to send messages. Each automated message has a `timing_label_assigned` struct containing the timing label (e.g., morning, afternoon, evening) and a confidence score. This recipe shows which timing windows the agent favors and how confident it is in those choices.

## Message count by timing label

```sql
-- BigQuery
SELECT
  timing_label_assigned.label_name  AS timing_label,
  COUNT(*)                          AS message_count
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY timing_label
ORDER BY message_count DESC;
```

## Timing label distribution by channel

Different channels may have different optimal send times. Break down timing choices per channel:

```sql
-- BigQuery
SELECT
  channel,
  timing_label_assigned.label_name  AS timing_label,
  COUNT(*)                          AS message_count,
  AVG(timing_label_assigned.score)  AS avg_confidence
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY channel, timing_label
ORDER BY channel, message_count DESC;
```

## Confidence score distribution

The `score` field on `timing_label_assigned` reflects how confident the agent is in the timing choice. Higher scores mean the agent has strong signal that this window works well for the contact.

```sql
-- BigQuery
SELECT
  timing_label_assigned.label_name          AS timing_label,
  ROUND(AVG(timing_label_assigned.score), 4) AS avg_score,
  MIN(timing_label_assigned.score)           AS min_score,
  MAX(timing_label_assigned.score)           AS max_score,
  COUNT(*)                                   AS message_count
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY timing_label
ORDER BY avg_score DESC;
```

## Output

| Column | Description |
|--------|-------------|
| `timing_label` | The timing window label (e.g., morning, afternoon, evening). |
| `message_count` | Number of messages assigned to this timing label. Skewed distributions mean the agent has found clear winners. |
| `avg_confidence` | Mean confidence score for the timing assignment. |
| `avg_score` / `min_score` / `max_score` | Summary statistics of the agent's confidence in each timing window. |
| `channel` | Delivery channel (in the per-channel breakdown). |

## Dialect Variants

### Snowflake

Snowflake stores structs as variants. Use colon notation to access fields:

```sql
SELECT
  timing_label_assigned:label_name::STRING  AS timing_label,
  COUNT(*)                                  AS message_count
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY timing_label
ORDER BY message_count DESC;
```

For the channel breakdown:

```sql
SELECT
  channel,
  timing_label_assigned:label_name::STRING  AS timing_label,
  COUNT(*)                                  AS message_count,
  AVG(timing_label_assigned:score::FLOAT)   AS avg_confidence
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY channel, timing_label
ORDER BY channel, message_count DESC;
```

### Databricks

Databricks uses the same dot notation as BigQuery for struct fields. The queries are identical to the BigQuery versions above.
