# Aampe Query Patterns

Common SQL patterns for analyzing Aampe data share tables. BigQuery syntax shown; see dialect notes at the bottom for Snowflake differences.

## Unnest Propensities

Find top contacts for a given offering:

```sql
SELECT cp.contact_id, o.label_name, o.probability
FROM AAMPE_CONTACT_PROFILES AS cp,
  UNNEST(cp.propensities_offering) AS o
WHERE o.label_name = 'YOUR_OFFERING'
ORDER BY o.probability DESC
LIMIT 100
```

Works the same for `propensities_value_proposition`, `propensities_tone`, `propensities_timeframe`, and `propensities_channel` (channel uses `channel_name` instead of `label_name`).

## Unnest Copy Assignment

Flatten label decisions to one row per message per label:

```sql
SELECT
  me.aampe_message_id,
  me.contact_id,
  c.action_set,
  c.action_name,
  c.probability AS posterior_mean,
  c.aggregated_signal AS concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS c
```

## Reward Analysis by Channel

```sql
SELECT
  channel,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_lift,
  SUM(reward_delta) AS total_lift,
  AVG(reward_baseline) AS avg_baseline
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY channel
ORDER BY avg_lift DESC
```

## Weekly Reward Trend

```sql
SELECT
  DATE_TRUNC(message_date, WEEK) AS week,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_lift
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY week
ORDER BY week
```

## Agent vs. Controlled Comparison

```sql
SELECT
  messaging_type,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_lift,
  AVG(message_diversity_score) AS avg_diversity
FROM AAMPE_MESSAGE_EVENTS
GROUP BY messaging_type
```

## Delivery Rate

```sql
SELECT
  channel,
  COUNT(*) AS attempts,
  COUNTIF(delivery_status = 'Delivered') AS delivered,
  ROUND(COUNTIF(delivery_status = 'Delivered') / COUNT(*), 4) AS delivery_rate
FROM AAMPE_MESSAGE_ATTEMPTS
GROUP BY channel
ORDER BY delivery_rate
```

## Timing Label Distribution

```sql
SELECT
  timing_label_assigned.label_name AS timing_label,
  channel,
  COUNT(*) AS messages,
  AVG(timing_label_assigned.score) AS avg_confidence
FROM AAMPE_MESSAGE_EVENTS
GROUP BY timing_label, channel
ORDER BY messages DESC
```

## Most Common Label Decisions

```sql
SELECT
  c.action_set,
  c.action_name,
  COUNT(*) AS times_assigned,
  AVG(c.probability) AS avg_posterior_mean,
  AVG(c.aggregated_signal) AS avg_concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS c
GROUP BY c.action_set, c.action_name
ORDER BY times_assigned DESC
```

## Join Messages with Events

```sql
SELECT
  me.contact_id,
  me.aampe_message_id,
  me.message_timestamp,
  ce.event_name,
  ce.event_timestamp,
  TIMESTAMP_DIFF(ce.event_timestamp, me.message_timestamp, HOUR) AS hours_to_event
FROM AAMPE_MESSAGE_EVENTS AS me
JOIN AAMPE_CONTACT_EVENTS_PARTIAL AS ce
  ON me.contact_id = ce.contact_id
  AND ce.event_timestamp > me.message_timestamp
  AND ce.event_timestamp < TIMESTAMP_ADD(me.message_timestamp, INTERVAL 24 HOUR)
```

## Snowflake Dialect Notes

| Pattern | BigQuery | Snowflake |
|---|---|---|
| UNNEST | `UNNEST(array) AS elem` | `LATERAL FLATTEN(input => ARRAY_COL) AS elem` then `elem.value:field::TYPE` |
| Struct access | `struct.field` | `struct:field::TYPE` |
| Date trunc | `DATE_TRUNC(date, WEEK)` | `DATE_TRUNC('WEEK', date)` |
| JSON extract | `JSON_EXTRACT_SCALAR(col, '$.key')` | `PARSE_JSON(COL):key::STRING` |
| COUNTIF | `COUNTIF(cond)` | `COUNT_IF(cond)` |
