# AGENTS.md

Context file for AI coding agents working with the Aampe data share. This repo provides semantic layer definitions, dbt models, SQL recipes, and dashboard templates for customers who receive Aampe data via Snowflake, BigQuery, or Databricks.

---

## Repo Structure

```
airlayer/          Semantic layer definitions (.view.yml)
dbt/               dbt package (staging + marts), macros for dialect dispatch
cookbook/          Numbered SQL recipes (BigQuery primary, Snowflake/Databricks variants)
hex/guides/        Markdown guides for Hex agent workspace context
snowflake/         Cortex Analyst semantic model and setup SQL
sample_data/       Synthetic parquet files + DuckDB init script
evidence/          Evidence dashboard template
docs/              Schema reference, domain concepts, FAQ
```

---

## Schema

### AAMPE_CONTACT_PROFILES

One row per contact. Propensity score arrays representing the agent's current estimate of labels preferences for each contact.

| Column | Type | Description |
|---|---|---|
| `contact_id` | STRING | Unique contact identifier. |
| `propensities_offering` | ARRAY\<STRUCT\<label_name STRING, label_id INT64, probability FLOAT64\>\> | Propensity scores per offering label. Sums to 1.0. |
| `propensities_value_proposition` | ARRAY\<STRUCT\<label_name STRING, label_id INT64, probability FLOAT64\>\> | Propensity scores per value proposition. Sums to 1.0. |
| `propensities_tone` | ARRAY\<STRUCT\<label_name STRING, label_id INT64, probability FLOAT64\>\> | Propensity scores per tone. Sums to 1.0. |
| `propensities_timeframe` | ARRAY\<STRUCT\<label_name STRING, probability FLOAT64\>\> | Propensity scores per timing window. Sums to 1.0. |
| `propensities_channel` | ARRAY\<STRUCT\<channel_name STRING, probability FLOAT64\>\> | Propensity scores per channel. Sums to 1.0. |

### AAMPE_MESSAGE_EVENTS

One row per successfully delivered message. Primary table for message performance and reward analysis.

| Column | Type | Description |
|---|---|---|
| `aampe_message_id` | STRING | Primary key. |
| `provider_message_id` | STRING | ID from messaging provider (Braze, Iterable, etc.). |
| `contact_id` | STRING | Contact identifier. |
| `message_timestamp` | TIMESTAMP | When the message was sent. |
| `received_timestamp` | TIMESTAMP | When delivery was confirmed. |
| `message_timezone` | STRING | Contact's timezone at send time. |
| `message_date` | DATE | Date of message_timestamp (partition key). |
| `message_formula_id` | INT64 | Numeric formula ID. |
| `message_formula_name` | STRING | Human-readable formula name. |
| `message_content` | STRUCT\<title STRING, body STRING\> | Message title and body. |
| `message_diversity_score` | FLOAT64 | How different from recent same-label messages. Higher = more diverse. |
| `reward_baseline` | FLOAT64 | Expected reward without the message (signal_before). |
| `reward_delta` | FLOAT64 | Incremental lift: signal_after - signal_before. Positive = outperformed. |
| `channel_assignment_id` | STRING | Decision ID for channel selection. |
| `channel` | STRING | Channel (push, email, sms). |
| `timing_assignment_id` | STRING | Decision ID for timing selection. |
| `timing_label_assigned` | STRUCT\<label_set STRING, label_id STRING, label_name STRING, score FLOAT64, assignment_type STRING\> | Timing window decision and confidence. |
| `trigger_id` | STRING | Trigger identifier. |
| `trigger_name` | STRING | Human-readable trigger name, or "no trigger". |
| `messaging_type` | STRING | "automated" (agent-optimized) or "controlled" (scheduled blast). |
| `copy_assignment_id` | STRING | Decision ID for copy selection. |
| `copy_assignment` | ARRAY\<STRUCT\<action_set_family STRING, action_set STRING, action_name STRING, probability FLOAT64, aggregated_signal FLOAT64\>\> | Label decisions. probability = posterior mean, aggregated_signal = concentration (α+β). |
| `tags` | ARRAY\<STRING\> | Tags from formula/campaign. |
| `message_to` | STRING | Delivery-to address. |
| `message_from` | STRING | Delivery-from address. |
| `click_action` | STRING | Click deeplink URL. |
| `image_url` | STRING | Image URL when present. |

### AAMPE_MESSAGE_ATTEMPTS

One row per queued message (includes failures). Use for delivery rate analysis.

| Column | Type | Description |
|---|---|---|
| `aampe_message_id` | STRING | Unique message identifier. |
| `provider_message_id` | STRING | ID from messaging provider. |
| `contact_id` | STRING | Contact identifier. |
| `message_timestamp` | TIMESTAMP | When the message was queued. |
| `message_date` | DATE | Date of message_timestamp. |
| `message_timezone` | STRING | Contact's timezone. |
| `channel` | STRING | Communication channel. |
| `message_formula_id` | INT64 | Numeric formula ID. |
| `message_formula_name` | STRING | Human-readable formula name. |
| `trigger_id` | STRING | Trigger identifier. |
| `copy_assignment_id` | STRING | Decision ID for copy assignment. |
| `message_content` | STRUCT\<title STRING, body STRING\> | Message content. |
| `tags` | ARRAY\<STRING\> | Tags from formula/campaign. |
| `delivery_status` | STRING | "Delivered" or "Failed". |

### AAMPE_CONTACT_EVENTS_PARTIAL

One row per contact event. Contains only Aampe-specific events (aampe_* prefix).

| Column | Type | Description |
|---|---|---|
| `event_instance_id` | STRING | Primary key. |
| `event_name` | STRING | Event name (aampe_* prefix). |
| `contact_id` | STRING | Contact identifier. |
| `event_timestamp` | TIMESTAMP | When the event occurred. |
| `event_date` | DATE | Date of event_timestamp. |
| `timezone` | STRING | Event timezone. |
| `metadata` | STRING (JSON) | JSON-encoded event metadata. Parse with JSON_EXTRACT or equivalent. |

---

## Domain Concepts

### Propensities

Each propensity array in `AAMPE_CONTACT_PROFILES` is a probability distribution over labels. Probabilities always sum to 1.0 within each array. Higher probability = the agent estimates this label will produce better outcomes for this contact. Propensities update over time as the agent collects more signal.

### Copy Assignment and Beta Posteriors

The `copy_assignment` array in `AAMPE_MESSAGE_EVENTS` contains one element per copy dimension (offering, value_proposition, tone, etc.). Each element uses the **mean-concentration parameterization** of a Beta distribution:

- `probability` = posterior mean = α / (α + β). Already the agent's estimated success rate — no computation needed.
- `aggregated_signal` = concentration = α + β. Total accumulated signal. Higher = more certain.

These are **snapshotted at decision time**.

A posterior mean near 1.0 with high concentration means strong confidence. Near 0.5 with low concentration means uncertainty. To recover alpha/beta: `alpha = probability * aggregated_signal`, `beta = (1 - probability) * aggregated_signal`.

### Reward

- `reward_baseline` = expected reward without sending the message.
- `reward_delta` = actual incremental lift. Positive means the message outperformed the baseline.

### Messaging Type

- `"automated"` = agent chose content, timing, and channel (per-contact optimization).
- `"controlled"` = scheduled blast (same content to all recipients). Use as a comparison group.

Always filter by `messaging_type` to exclude controlled messages when analyzing agent performance.

### Diversity Score

`message_diversity_score` measures how syntaictically different a message is from recent messages with the same labels. Prevents repetitive messaging.

### Message Attempts vs. Events

`AAMPE_MESSAGE_EVENTS` = delivered messages with full performance data. `AAMPE_MESSAGE_ATTEMPTS` = all queued messages including failures. Use attempts for delivery rate analysis.

---

## Common Query Patterns

### UNNEST copy_assignment (BigQuery)

```sql
SELECT
  me.aampe_message_id,
  c.action_set,
  c.action_name,
  c.probability AS posterior_mean,
  c.aggregated_signal AS concentration
FROM AAMPE_MESSAGE_EVENTS AS me,
  UNNEST(me.copy_assignment) AS c
```

### UNNEST propensities (BigQuery)

```sql
SELECT
  cp.contact_id,
  o.label_name AS offering,
  o.probability
FROM AAMPE_CONTACT_PROFILES AS cp,
  UNNEST(cp.propensities_offering) AS o
WHERE o.probability > 0.3
ORDER BY o.probability DESC
```

### Reward analysis

```sql
SELECT
  channel,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_lift,
  AVG(reward_baseline) AS avg_baseline
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY channel
ORDER BY avg_lift DESC
```

### Delivery rate

```sql
SELECT
  channel,
  COUNT(*) AS attempts,
  COUNTIF(delivery_status = 'Delivered') AS delivered,
  COUNTIF(delivery_status = 'Delivered') / COUNT(*) AS delivery_rate
FROM AAMPE_MESSAGE_ATTEMPTS
GROUP BY channel
```

### Agent vs. controlled comparison

```sql
SELECT
  messaging_type,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_lift
FROM AAMPE_MESSAGE_EVENTS
GROUP BY messaging_type
```

---

## Cross-Dialect UNNEST Syntax

### BigQuery

```sql
FROM table, UNNEST(array_column) AS elem
```

### Snowflake

```sql
FROM table, LATERAL FLATTEN(input => table.ARRAY_COLUMN) AS elem
-- Access fields: elem.value:field_name::TYPE
```

### Databricks

```sql
FROM table
LATERAL VIEW EXPLODE(table.array_column) AS elem
```

### JSON metadata (AAMPE_CONTACT_EVENTS_PARTIAL)

| Dialect | Syntax |
|---|---|
| BigQuery | `JSON_EXTRACT_SCALAR(metadata, '$.key')` |
| Snowflake | `PARSE_JSON(METADATA):key::STRING` |
| Databricks | `metadata:key` or `get_json_object(metadata, '$.key')` |

---

## Naming Conventions

- dbt staging models: `stg_aampe__` prefix
- dbt mart models: `aampe__` prefix
- Cookbook files: numbered snake_case (e.g., `01_top_users_by_propensity.md`)
- Airlayer base views: match raw table names
