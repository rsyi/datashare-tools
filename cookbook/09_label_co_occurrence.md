# Label Co-occurrence

See which label pairs the agent tends to assign together. For example, does the agent pair a specific offering with a specific tone? This surfaces learned label combinations that drive performance.

## Most common label pairs within the same message

```sql
-- BigQuery
SELECT
  a.action_set AS label_set_1,
  a.action_name AS label_1,
  b.action_set AS label_set_2,
  b.action_name AS label_2,
  COUNT(DISTINCT me.aampe_message_id) AS messages,
  AVG(me.reward_delta) AS avg_reward_delta
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS a,
  UNNEST(me.copy_assignment) AS b
WHERE me.messaging_type = 'automated'
  AND a.action_set < b.action_set
GROUP BY a.action_set, a.action_name, b.action_set, b.action_name
ORDER BY messages DESC
LIMIT 50;
```

The `a.action_set < b.action_set` filter avoids duplicate pairs and same-set self-joins (since each message only has one label per set).

## Output

| Column | Description |
|---|---|
| `label_set_1`, `label_set_2` | The two label sets (e.g., "offering" + "tone"). |
| `label_1`, `label_2` | The specific labels paired together. |
| `messages` | How many messages used this exact combination. |
| `avg_reward_delta` | Average reward lift for messages with this combination. |

## Variation: top pairs for a specific label set combination

```sql
-- BigQuery
SELECT
  a.action_name AS offering,
  b.action_name AS tone,
  COUNT(DISTINCT me.aampe_message_id) AS messages,
  AVG(me.reward_delta) AS avg_reward_delta
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS a,
  UNNEST(me.copy_assignment) AS b
WHERE me.messaging_type = 'automated'
  AND a.action_set = 'Offering'
  AND b.action_set = 'Tone'
GROUP BY offering, tone
ORDER BY avg_reward_delta DESC;
```

## Dialect variants

### Snowflake

```sql
SELECT
  a.value:action_set::STRING AS label_set_1,
  a.value:action_name::STRING AS label_1,
  b.value:action_set::STRING AS label_set_2,
  b.value:action_name::STRING AS label_2,
  COUNT(DISTINCT me.AAMPE_MESSAGE_ID) AS messages,
  AVG(me.REWARD_DELTA) AS avg_reward_delta
FROM AAMPE_MESSAGE_EVENTS AS me,
  LATERAL FLATTEN(input => me.COPY_ASSIGNMENT) AS a,
  LATERAL FLATTEN(input => me.COPY_ASSIGNMENT) AS b
WHERE me.MESSAGING_TYPE = 'automated'
  AND a.value:action_set::STRING < b.value:action_set::STRING
GROUP BY label_set_1, label_1, label_set_2, label_2
ORDER BY messages DESC
LIMIT 50;
```

### Databricks

```sql
SELECT
  a.action_set AS label_set_1,
  a.action_name AS label_1,
  b.action_set AS label_set_2,
  b.action_name AS label_2,
  COUNT(DISTINCT me.aampe_message_id) AS messages,
  AVG(me.reward_delta) AS avg_reward_delta
FROM AAMPE_MESSAGE_EVENTS AS me
LATERAL VIEW EXPLODE(me.copy_assignment) AS a
LATERAL VIEW EXPLODE(me.copy_assignment) AS b
WHERE me.messaging_type = 'automated'
  AND a.action_set < b.action_set
GROUP BY a.action_set, a.action_name, b.action_set, b.action_name
ORDER BY messages DESC
LIMIT 50;
```
