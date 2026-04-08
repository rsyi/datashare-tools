# Aampe Data Share Schema Guide

This guide describes the tables available in the Aampe data share. Use it as a reference when writing SQL in Hex.

## Tables

### AAMPE_CONTACT_PROFILES

One row per contact. Contains propensity score arrays — probability distributions over label sets.

| Column | Type | Notes |
|---|---|---|
| `contact_id` | STRING | Primary key |
| `propensities_offering` | ARRAY<STRUCT<label_name, label_id, probability>> | Offering propensities. Sum to 1.0. |
| `propensities_value_proposition` | ARRAY<STRUCT<label_name, label_id, probability>> | Value proposition propensities. Sum to 1.0. |
| `propensities_tone` | ARRAY<STRUCT<label_name, label_id, probability>> | Tone propensities. Sum to 1.0. |
| `propensities_timeframe` | ARRAY<STRUCT<label_name, probability>> | Timing window propensities. Sum to 1.0. |
| `propensities_channel` | ARRAY<STRUCT<channel_name, probability>> | Channel propensities. Sum to 1.0. |

To query propensities, UNNEST the array:

```sql
SELECT cp.contact_id, o.label_name, o.probability
FROM AAMPE_CONTACT_PROFILES AS cp,
  UNNEST(cp.propensities_offering) AS o
ORDER BY o.probability DESC
```

### AAMPE_MESSAGE_EVENTS

One row per delivered message. The primary table for message performance analysis.

| Column | Type | Notes |
|---|---|---|
| `aampe_message_id` | STRING | Primary key |
| `provider_message_id` | STRING | ID from messaging provider (Braze, Iterable, etc.) |
| `contact_id` | STRING | |
| `message_timestamp` | TIMESTAMP | When the message was sent |
| `received_timestamp` | TIMESTAMP | When delivery was confirmed |
| `message_timezone` | STRING | Contact's timezone at send time |
| `message_date` | DATE | Date of message_timestamp |
| `message_formula_id` | INT64 | Formula numeric ID |
| `message_formula_name` | STRING | Formula name |
| `message_content` | STRUCT<title, body> | Access: `message_content.title`, `message_content.body` |
| `message_diversity_score` | FLOAT64 | Higher = more different from recent same-label messages |
| `reward_baseline` | FLOAT64 | Expected reward without the message |
| `reward_delta` | FLOAT64 | Incremental lift (signal_after - signal_before) |
| `channel_assignment_id` | STRING | Channel decision ID |
| `channel` | STRING | push, email, sms, etc. |
| `timing_assignment_id` | STRING | Timing decision ID |
| `timing_label_assigned` | STRUCT | Access: `timing_label_assigned.label_name`, `.score`, `.assignment_type` |
| `trigger_id` | STRING | |
| `trigger_name` | STRING | "no trigger" if not triggered |
| `messaging_type` | STRING | "automated" or "controlled" |
| `copy_assignment_id` | STRING | Copy decision ID |
| `copy_assignment` | ARRAY<STRUCT> | Label decisions with Beta posterior params (see below) |
| `tags` | ARRAY<STRING> | |
| `message_to` | STRING | Delivery-to address |
| `message_from` | STRING | Delivery-from address |
| `click_action` | STRING | Deeplink URL |
| `image_url` | STRING | |

**copy_assignment elements:**

Each element has: `action_set_family` (always "copy"), `action_set` (e.g., "offering"), `action_name` (e.g., "Food"), `probability` (posterior mean), `aggregated_signal` (concentration).

The `probability` field **is** the posterior mean — no computation needed. `aggregated_signal` is the concentration (α+β) — higher means more data and more certain estimates.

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

### AAMPE_MESSAGE_ATTEMPTS

One row per queued message. Includes messages that failed delivery.

| Column | Type | Notes |
|---|---|---|
| `aampe_message_id` | STRING | |
| `provider_message_id` | STRING | |
| `contact_id` | STRING | |
| `message_timestamp` | TIMESTAMP | When queued |
| `message_date` | DATE | |
| `message_timezone` | STRING | |
| `channel` | STRING | |
| `message_formula_id` | INT64 | |
| `message_formula_name` | STRING | |
| `trigger_id` | STRING | |
| `copy_assignment_id` | STRING | |
| `message_content` | STRUCT | |
| `tags` | ARRAY<STRING> | |
| `delivery_status` | STRING | "Delivered" or "Failed" |

### AAMPE_CONTACT_EVENTS_PARTIAL

One row per Aampe-specific contact event (aampe_* prefix events only).

| Column | Type | Notes |
|---|---|---|
| `event_instance_id` | STRING | Primary key |
| `event_name` | STRING | Always starts with aampe_ |
| `contact_id` | STRING | |
| `event_timestamp` | TIMESTAMP | |
| `event_date` | DATE | |
| `timezone` | STRING | |
| `metadata` | STRING (JSON) | Parse with `JSON_EXTRACT_SCALAR(metadata, '$.key')` |
