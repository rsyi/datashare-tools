# Channel Performance Comparison

Compare reward lift and volume across messaging channels. This helps answer which channels the agent is extracting the most value from and where controlled (blast) sends stack up.

## Reward lift by channel and messaging type

```sql
-- BigQuery
SELECT
  channel,
  messaging_type,
  COUNT(*)              AS message_count,
  AVG(reward_baseline)  AS avg_baseline,
  AVG(reward_delta)     AS avg_reward_lift
FROM AAMPE_MESSAGE_EVENTS
GROUP BY channel, messaging_type
ORDER BY channel, messaging_type;
```

This gives you a side-by-side view of automated vs. controlled performance for each channel. Automated messages should generally show higher `avg_reward_lift` because the agent optimizes content and timing; controlled messages are sent as-is.

## Reward lift by channel and formula

To drill into which message formulas perform best within each channel:

```sql
-- BigQuery
SELECT
  channel,
  message_formula_name,
  messaging_type,
  COUNT(*)              AS message_count,
  AVG(reward_delta)     AS avg_reward_lift
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY channel, message_formula_name, messaging_type
ORDER BY channel, avg_reward_lift DESC;
```

## Output

| Column | Description |
|--------|-------------|
| `channel` | The delivery channel (e.g., push, email, SMS, in-app). |
| `messaging_type` | `"automated"` (agent-optimized) or `"controlled"` (scheduled blast). |
| `message_count` | Total messages sent for this group. |
| `avg_baseline` | Mean expected reward. |
| `avg_reward_lift` | Mean `reward_delta`. Compare across channels to see where optimization adds the most value. |
| `message_formula_name` | The message template used (in the formula breakdown query). |

## Dialect Variants

The queries above use standard SQL and run identically on Snowflake and Databricks with no syntax changes.
