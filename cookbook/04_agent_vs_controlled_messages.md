# Agent vs. Controlled Messages

Compare agent-optimized messages (`messaging_type = 'automated'`) against controlled messages (`messaging_type = 'controlled'`). Automated messages are individually optimized by the Aampe agent for content, timing, and channel. Controlled messages are scheduled blasts that bypass agent optimization — they serve as a baseline for measuring lift.

## Overall comparison

```sql
-- BigQuery
SELECT
  messaging_type,
  COUNT(*)                       AS message_count,
  AVG(reward_delta)              AS avg_reward_lift,
  AVG(message_diversity_score)   AS avg_diversity_score
FROM AAMPE_MESSAGE_EVENTS
GROUP BY messaging_type
ORDER BY messaging_type;
```

## Comparison by channel

Break down the same metrics per channel to see where optimization has the largest impact:

```sql
-- BigQuery
SELECT
  channel,
  messaging_type,
  COUNT(*)                       AS message_count,
  AVG(reward_delta)              AS avg_reward_lift,
  AVG(message_diversity_score)   AS avg_diversity_score
FROM AAMPE_MESSAGE_EVENTS
GROUP BY channel, messaging_type
ORDER BY channel, messaging_type;
```

## Output

| Column | Description |
|--------|-------------|
| `messaging_type` | `"automated"` or `"controlled"`. |
| `message_count` | Volume of messages in each group. |
| `avg_reward_lift` | Mean `reward_delta`. Automated messages should show higher lift; controlled messages typically hover near zero. |
| `avg_diversity_score` | Mean `message_diversity_score`. Automated messages generally have higher diversity because the agent varies content per contact. Controlled messages send the same content to everyone, so diversity is low or zero. |

## Interpreting the results

- A positive `avg_reward_lift` gap between automated and controlled quantifies the value the agent adds.
- `avg_diversity_score` shows how much the agent personalizes. Higher diversity means contacts receive more varied messaging, which reduces fatigue and improves signal quality over time.
- If a specific channel shows little difference between automated and controlled, it may indicate the agent has limited action space on that channel (fewer templates, fewer label options).

## Dialect Variants

These queries use standard SQL and run identically on Snowflake and Databricks with no syntax changes.
