# Message Diversity Analysis

Understand how diverse the agent's message selections are. `message_diversity_score` is a per-message metric that reflects how varied the content is relative to what the contact has received before. The `copy_assignment` array shows exactly which labels the agent chose and how confident it was.

## Distribution of diversity scores

```sql
-- BigQuery
SELECT
  ROUND(message_diversity_score, 1)  AS diversity_bucket,
  COUNT(*)                           AS message_count
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY diversity_bucket
ORDER BY diversity_bucket;
```

This gives a histogram of diversity scores in 0.1-width buckets. A concentration at low values means the agent is converging on preferred content for each contact; a spread across higher values means it is still exploring.

## Most frequently assigned labels

UNNEST `copy_assignment` to see which labels appear most often across all automated messages:

```sql
-- BigQuery
SELECT
  ca.action_set       AS label_set,
  ca.action_name      AS label,
  COUNT(*)             AS times_assigned,
  AVG(ca.probability)  AS avg_posterior_mean,
  AVG(ca.aggregated_signal) AS avg_concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
     UNNEST(me.copy_assignment) AS ca
WHERE me.messaging_type = 'automated'
GROUP BY ca.action_set, ca.action_name
ORDER BY times_assigned DESC;
```

## Agent confidence by label set

The `probability` field is the posterior mean — the agent's estimated success rate for a label-contact pair. Values near 0.5 indicate uncertainty; values near 0 or 1 indicate strong signal. The `aggregated_signal` field (concentration) tells you how much data backs the estimate.

```sql
-- BigQuery
SELECT
  ca.action_set                     AS label_set,
  COUNT(*)                          AS assignments,
  AVG(ca.probability)               AS avg_posterior_mean,
  STDDEV(ca.probability)            AS stddev_posterior_mean,
  AVG(ca.aggregated_signal)         AS avg_concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
     UNNEST(me.copy_assignment) AS ca
WHERE me.messaging_type = 'automated'
GROUP BY ca.action_set
ORDER BY ca.action_set;
```

## Output

| Column | Description |
|--------|-------------|
| `diversity_bucket` | Rounded diversity score. |
| `label_set` | The action set (e.g., offering, tone, value proposition). |
| `label` | The specific label chosen by the agent. |
| `times_assigned` | How often this label was selected across all messages. |
| `avg_posterior_mean` | Mean of the `probability` field (which is already the posterior mean). Higher means the agent is more confident this label drives engagement. |
| `avg_concentration` | Mean of the `aggregated_signal` field (α + β). Higher means more data backing the estimates. |
| `stddev_posterior_mean` | Standard deviation of the posterior mean. Low values mean consistent confidence; high values mean it varies across contacts. |

## Dialect Variants

### Snowflake

Replace UNNEST with LATERAL FLATTEN and use variant access:

```sql
SELECT
  elem.value:action_set::STRING       AS label_set,
  elem.value:action_name::STRING      AS label,
  COUNT(*)                            AS times_assigned,
  AVG(elem.value:probability::FLOAT)  AS avg_posterior_mean,
  AVG(elem.value:aggregated_signal::FLOAT) AS avg_concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
     LATERAL FLATTEN(input => me.COPY_ASSIGNMENT) AS elem
WHERE me.MESSAGING_TYPE = 'automated'
GROUP BY label_set, label
ORDER BY times_assigned DESC;
```

### Databricks

Replace UNNEST with LATERAL VIEW EXPLODE:

```sql
SELECT
  ca.action_set       AS label_set,
  ca.action_name      AS label,
  COUNT(*)             AS times_assigned,
  AVG(ca.probability)  AS avg_posterior_mean,
  AVG(ca.aggregated_signal) AS avg_concentration
FROM AAMPE_MESSAGE_EVENTS AS me
LATERAL VIEW EXPLODE(me.copy_assignment) AS ca
WHERE me.messaging_type = 'automated'
GROUP BY ca.action_set, ca.action_name
ORDER BY times_assigned DESC;
```
