# Label Usage Over Time

Track how often each label is assigned across messages, day by day. This shows how the agent's label preferences shift as it learns — useful for spotting labels that are gaining or losing favor across your user base.

## Daily label counts for a single label set

```sql
-- BigQuery
SELECT
  ca.action_set,
  ca.action_name,
  DATE(me.message_timestamp) AS day,
  COUNT(me.aampe_message_id) AS messages
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS ca
WHERE ca.action_set = 'ValueProposition'
GROUP BY ca.action_set, ca.action_name, day
ORDER BY day, messages DESC;
```

Replace `'ValueProposition'` with any label set: `'Offering'`, `'Tone'`, etc. Remove the WHERE clause to see all label sets at once.

## Output

| Column | Description |
|---|---|
| `action_set` | The label set (e.g., ValueProposition, Offering, Tone). |
| `action_name` | The specific label chosen. |
| `day` | Date the messages were sent. |
| `messages` | Number of messages that used this label on this day. |

## Variations

### Filter to agent-optimized messages only

Add `AND me.messaging_type = 'automated'` to the WHERE clause. Controlled messages don't reflect agent learning, so exclude them when analyzing how agent preferences evolve.

### Include average posterior mean

See how confident the agent is when selecting each label:

```sql
-- BigQuery
SELECT
  ca.action_set,
  ca.action_name,
  DATE(me.message_timestamp) AS day,
  COUNT(me.aampe_message_id) AS messages,
  AVG(ca.probability) AS avg_posterior_mean,
  AVG(ca.aggregated_signal) AS avg_concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS ca
WHERE ca.action_set = 'ValueProposition'
  AND me.messaging_type = 'automated'
GROUP BY ca.action_set, ca.action_name, day
ORDER BY day, messages DESC;
```

A label whose `avg_posterior_mean` is rising over time while `messages` grows means the agent is both learning and exploiting that label more heavily.

### Using the dbt staging model

If you've run the dbt package, `stg_aampe__message_labels` already has the array flattened:

```sql
SELECT
  action_set,
  action_name,
  message_date AS day,
  COUNT(*) AS messages,
  AVG(posterior_mean) AS avg_posterior_mean
FROM stg_aampe__message_labels
WHERE action_set = 'ValueProposition'
GROUP BY action_set, action_name, day
ORDER BY day, messages DESC;
```

## Dialect variants

### Snowflake

```sql
SELECT
  ca.value:action_set::STRING AS action_set,
  ca.value:action_name::STRING AS action_name,
  DATE(me.MESSAGE_TIMESTAMP) AS day,
  COUNT(me.AAMPE_MESSAGE_ID) AS messages
FROM AAMPE_MESSAGE_EVENTS AS me,
  LATERAL FLATTEN(input => me.COPY_ASSIGNMENT) AS ca
WHERE ca.value:action_set::STRING = 'ValueProposition'
GROUP BY action_set, action_name, day
ORDER BY day, messages DESC;
```

### Databricks

```sql
SELECT
  ca.action_set,
  ca.action_name,
  DATE(me.message_timestamp) AS day,
  COUNT(me.aampe_message_id) AS messages
FROM AAMPE_MESSAGE_EVENTS AS me
LATERAL VIEW EXPLODE(me.copy_assignment) AS ca
WHERE ca.action_set = 'ValueProposition'
GROUP BY ca.action_set, ca.action_name, day
ORDER BY day, messages DESC;
```
