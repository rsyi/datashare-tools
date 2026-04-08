# Weekly Reward Lift

Track the average reward lift from agent-optimized messages over time. `reward_delta` measures the actual lift above the expected baseline (`reward_baseline`) for each message. Only automated messages (those where the agent chose content and timing) have a meaningful `reward_delta`; controlled messages bypass optimization and are excluded here.

## Average reward lift by week

```sql
-- BigQuery
SELECT
  DATE_TRUNC(message_date, WEEK)  AS week,
  COUNT(*)                        AS message_count,
  AVG(reward_delta)               AS avg_reward_lift,
  AVG(reward_baseline)            AS avg_baseline
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY week
ORDER BY week;
```

## Output

| Column | Description |
|--------|-------------|
| `week` | Start of the ISO week. |
| `message_count` | Number of automated messages sent that week. |
| `avg_reward_lift` | Mean `reward_delta` — positive values indicate the agent is generating lift above baseline. |
| `avg_baseline` | Mean expected reward before optimization. Useful for context: a small lift on a high baseline is still valuable. |

## Dialect Variants

### Snowflake

```sql
SELECT
  DATE_TRUNC('WEEK', message_date)  AS week,
  COUNT(*)                          AS message_count,
  AVG(reward_delta)                 AS avg_reward_lift,
  AVG(reward_baseline)              AS avg_baseline
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY week
ORDER BY week;
```

The only difference is `DATE_TRUNC` argument order: Snowflake takes the part first (`'WEEK'`), BigQuery takes the column first.

### Databricks

The query is identical to BigQuery. Databricks `DATE_TRUNC` uses the same `DATE_TRUNC('WEEK', message_date)` syntax as Snowflake:

```sql
SELECT
  DATE_TRUNC('WEEK', message_date)  AS week,
  COUNT(*)                          AS message_count,
  AVG(reward_delta)                 AS avg_reward_lift,
  AVG(reward_baseline)              AS avg_baseline
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY week
ORDER BY week;
```
