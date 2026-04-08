# Label Learning Velocity

Track how the agent's confidence in labels evolves over time for individual contacts. The `probability` field (posterior mean) and `aggregated_signal` (concentration) in `copy_assignment` are frozen at decision time, so comparing them across messages reveals the agent's learning trajectory.

## Posterior mean trend by label over time

```sql
-- BigQuery
SELECT
  DATE_TRUNC(me.message_date, WEEK) AS week,
  ca.action_set,
  ca.action_name,
  COUNT(*) AS assignments,
  AVG(ca.probability) AS avg_posterior_mean,
  AVG(ca.aggregated_signal) AS avg_concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS ca
WHERE me.messaging_type = 'automated'
GROUP BY week, ca.action_set, ca.action_name
ORDER BY ca.action_set, ca.action_name, week;
```

Look for labels where `avg_posterior_mean` is rising while `avg_concentration` grows — the agent is both gaining confidence and accumulating data. Labels where concentration grows but posterior mean drops are being learned as ineffective.

## Per-contact learning for a specific label

```sql
-- BigQuery
SELECT
  me.contact_id,
  me.message_date,
  ca.action_name,
  ca.probability AS posterior_mean,
  ca.aggregated_signal AS concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS ca
WHERE ca.action_set = 'Offering'
  AND ca.action_name = 'your_label_here'
  AND me.messaging_type = 'automated'
ORDER BY me.contact_id, me.message_date;
```

Plot `posterior_mean` over time per contact to see individual learning curves.

## Fastest-converging label-contact pairs

Which contacts has the agent learned the most about? High concentration with extreme posterior mean (near 0 or 1) indicates strong learned preference.

```sql
-- BigQuery
SELECT
  me.contact_id,
  ca.action_set,
  ca.action_name,
  ca.probability AS posterior_mean,
  ca.aggregated_signal AS concentration,
  me.message_date
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS ca
WHERE me.messaging_type = 'automated'
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY me.contact_id, ca.action_set, ca.action_name
  ORDER BY me.message_timestamp DESC
) = 1
ORDER BY ca.aggregated_signal DESC
LIMIT 100;
```

This takes the most recent observation per contact-label pair and ranks by concentration.

## Output

| Column | Description |
|---|---|
| `avg_posterior_mean` | Average of the `probability` field. Trending up = agent learning the label works. |
| `avg_concentration` | Average of the `aggregated_signal` field. Growing = agent accumulating more data. |
| `assignments` | How often the label was selected. Rising count + rising posterior mean = exploitation. |

## Dialect variants

### Snowflake

Replace UNNEST with LATERAL FLATTEN. Replace `QUALIFY` with a subquery:

```sql
SELECT
  me.CONTACT_ID,
  ca.value:action_set::STRING AS action_set,
  ca.value:action_name::STRING AS action_name,
  ca.value:probability::FLOAT AS posterior_mean,
  ca.value:aggregated_signal::FLOAT AS concentration,
  me.MESSAGE_DATE
FROM AAMPE_MESSAGE_EVENTS AS me,
  LATERAL FLATTEN(input => me.COPY_ASSIGNMENT) AS ca
WHERE me.MESSAGING_TYPE = 'automated'
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY me.CONTACT_ID,
    ca.value:action_set::STRING,
    ca.value:action_name::STRING
  ORDER BY me.MESSAGE_TIMESTAMP DESC
) = 1
ORDER BY concentration DESC
LIMIT 100;
```

Snowflake supports QUALIFY natively.

### Databricks

```sql
SELECT *
FROM (
  SELECT
    me.contact_id,
    ca.action_set,
    ca.action_name,
    ca.probability AS posterior_mean,
    ca.aggregated_signal AS concentration,
    me.message_date,
    ROW_NUMBER() OVER (
      PARTITION BY me.contact_id, ca.action_set, ca.action_name
      ORDER BY me.message_timestamp DESC
    ) AS rn
  FROM AAMPE_MESSAGE_EVENTS AS me
  LATERAL VIEW EXPLODE(me.copy_assignment) AS ca
  WHERE me.messaging_type = 'automated'
) sub
WHERE rn = 1
ORDER BY concentration DESC
LIMIT 100;
```
