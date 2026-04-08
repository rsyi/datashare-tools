# Schema Reference

Complete field-level documentation for all Aampe data share tables.

---

## AAMPE_CONTACT_PROFILES

One row per contact. Contains propensity score arrays that represent the Aampe agent's current estimate of optimal label selection for each contact.

| Column | Type | Description |
|---|---|---|
| `contact_id` | STRING | Unique identifier for the contact. |
| `propensities_offering` | ARRAY\<STRUCT\> | Propensity scores for each offering label. Probabilities sum to 1.0 within this array. |
| `propensities_value_proposition` | ARRAY\<STRUCT\> | Propensity scores for each value proposition label. Probabilities sum to 1.0. |
| `propensities_tone` | ARRAY\<STRUCT\> | Propensity scores for each tone label. Probabilities sum to 1.0. |
| `propensities_timeframe` | ARRAY\<STRUCT\> | Propensity scores for each timing window. Probabilities sum to 1.0. |
| `propensities_channel` | ARRAY\<STRUCT\> | Propensity scores for each channel. Probabilities sum to 1.0. |

### Struct shapes

**`propensities_offering`, `propensities_value_proposition`, `propensities_tone`** each contain elements of the form:

```json
{
  "label_name": "discount_20_pct",
  "label_id": 42,
  "probability": 0.35
}
```

- `label_name` (STRING) — Human-readable label name.
- `label_id` (INT64) — Numeric label identifier.
- `probability` (FLOAT64) — Agent's estimated probability of selecting this label for the contact. All probabilities in the array sum to 1.0.

**`propensities_timeframe`** elements:

```json
{
  "label_name": "morning",
  "probability": 0.45
}
```

- `label_name` (STRING) — Timing window name.
- `probability` (FLOAT64) — Probability of selecting this timing window. Sums to 1.0.

**`propensities_channel`** elements:

```json
{
  "channel_name": "push",
  "probability": 0.60
}
```

- `channel_name` (STRING) — Channel name (e.g., push, email, sms).
- `probability` (FLOAT64) — Probability of selecting this channel. Sums to 1.0.

---

## AAMPE_MESSAGE_EVENTS

One row per successfully delivered message. This is the primary table for message performance and reward analysis. Contains full assignment data (copy, channel, timing) and reward metrics.

| Column | Type | Description |
|---|---|---|
| `aampe_message_id` | STRING | Primary key. Aampe's unique message identifier. |
| `provider_message_id` | STRING | ID from the messaging provider (Braze, Iterable, etc.). May be null. |
| `contact_id` | STRING | Unique identifier for the contact. |
| `message_timestamp` | TIMESTAMP | When the message was sent. |
| `received_timestamp` | TIMESTAMP | When the provider confirmed delivery. |
| `message_timezone` | STRING | Timezone of the contact at send time. |
| `message_formula_id` | INT64 | Numeric ID for the message formula. |
| `message_formula_name` | STRING | Human-readable formula name. |
| `message_content` | STRUCT | Message title and body text. |
| `message_diversity_score` | FLOAT64 | How different this message is from recent messages with the same labels. Higher = more diverse. |
| `reward_baseline` | FLOAT64 | Sum of event rewards before the message was sent. Represents the expected reward level without message intervention. |
| `reward_delta` | FLOAT64 | Incremental reward lift: (sum of event rewards after) - (sum before). Positive = user activity increased following the message. |
| `channel_assignment_id` | STRING | Decision ID for channel selection. |
| `channel` | STRING | Communication channel (e.g., push, email, sms). |
| `timing_assignment_id` | STRING | Decision ID for timing selection. |
| `timing_label_assigned` | STRUCT | The timing decision: which time window was chosen and the agent's confidence. |
| `trigger_id` | STRING | Trigger identifier. Present even for non-triggered messages. |
| `trigger_name` | STRING | Human-readable trigger name, or `"no trigger"`. |
| `messaging_type` | STRING | `"automated"` (agent-decided) or `"controlled"` (scheduled blast). |
| `copy_assignment_id` | STRING | Decision ID for copy element selection. |
| `copy_assignment` | ARRAY\<STRUCT\> | Array of label decisions. Each element is one copy dimension with Beta distribution parameters in mean-concentration form. |
| `tags` | ARRAY\<STRING\> | Tags from the formula/campaign. |
| `message_to` | STRING | Delivery-to address. |
| `message_from` | STRING | Delivery-from address. |
| `message_date` | DATE | Date of `message_timestamp` (for partitioning). |
| `click_action` | STRING | What happens on click (e.g., deeplink URL). |
| `image_url` | STRING | Image URL when present. |

### Struct shapes

**`message_content`**:

```json
{
  "title": "Check out our new arrivals",
  "body": "We think you'll love these picks."
}
```

- `title` (STRING) — Message title/subject.
- `body` (STRING) — Message body text.

**`timing_label_assigned`**:

```json
{
  "label_set": "timing",
  "label_id": "14",
  "label_name": "morning",
  "score": 0.72,
  "assignment_type": "optimized"
}
```

- `label_set` (STRING) — Always `"timing"`.
- `label_id` (STRING) — Timing label identifier.
- `label_name` (STRING) — Human-readable timing window name.
- `score` (FLOAT64) — Agent's confidence score for this selection.
- `assignment_type` (STRING) — How this assignment was made.

**`copy_assignment`** elements:

```json
{
  "action_set_family": "copy",
  "action_set": "offering",
  "action_name": "electronics",
  "probability": 0.72,
  "aggregated_signal": 45.3
}
```

- `action_set_family` (STRING) — Always `"copy"` for content decisions.
- `action_set` (STRING) — Label set (e.g., offering, value_proposition, tone).
- `action_name` (STRING) — Specific label chosen.
- `probability` (FLOAT64) — Posterior mean: α / (α + β). The agent's estimated success rate for this label-contact pair. Range 0–1.
- `aggregated_signal` (FLOAT64) — Concentration: α + β. Total accumulated signal. Higher = more certain estimate.
- To recover underlying parameters: `alpha = probability * aggregated_signal`, `beta = (1 - probability) * aggregated_signal`.

---

## AAMPE_MESSAGE_ATTEMPTS

One row per message attempt (queued). Includes messages that failed delivery. Use this table when you need to account for delivery failures or measure delivery rates.

| Column | Type | Description |
|---|---|---|
| `aampe_message_id` | STRING | Unique message identifier. |
| `provider_message_id` | STRING | ID from the messaging provider. |
| `contact_id` | STRING | Unique identifier for the contact. |
| `message_timestamp` | TIMESTAMP | When the message was queued. |
| `message_date` | DATE | Date portion of `message_timestamp`. |
| `message_timezone` | STRING | Timezone of the contact. |
| `channel` | STRING | Communication channel. |
| `message_formula_id` | INT64 | Numeric ID for the message formula. |
| `message_formula_name` | STRING | Human-readable formula name. |
| `trigger_id` | STRING | Trigger identifier. |
| `copy_assignment_id` | STRING | Decision ID for copy assignment. |
| `message_content` | STRUCT | Message content (title, body, etc.). |
| `tags` | ARRAY\<STRING\> | Tags from formula/campaign. |
| `delivery_status` | STRING | `"Delivered"` or `"Failed"`. |

### Struct shapes

**`message_content`** follows the same shape as in `AAMPE_MESSAGE_EVENTS`:

```json
{
  "title": "Check out our new arrivals",
  "body": "We think you'll love these picks."
}
```

---

## AAMPE_CONTACT_EVENTS_PARTIAL

One row per contact event. This table contains only Aampe-specific events (event names with an `aampe_*` prefix), not the full universe of customer events.

| Column | Type | Description |
|---|---|---|
| `event_instance_id` | STRING | Primary key. Unique event instance identifier. |
| `event_name` | STRING | Name of the event (`aampe_*` prefix). |
| `contact_id` | STRING | Unique identifier for the contact. |
| `event_timestamp` | TIMESTAMP | When the event occurred. |
| `event_date` | DATE | Date portion of `event_timestamp`. |
| `timezone` | STRING | Timezone of the event. |
| `metadata` | STRING (JSON) | JSON string containing event metadata. Parse with `JSON_EXTRACT` or equivalent. |

### Working with metadata

The `metadata` column is a JSON-encoded string. In BigQuery:

```sql
SELECT
  event_instance_id,
  event_name,
  JSON_EXTRACT_SCALAR(metadata, '$.key') AS key_value
FROM AAMPE_CONTACT_EVENTS_PARTIAL
WHERE event_name = 'aampe_message_opened'
```
