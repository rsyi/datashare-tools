# Aampe Data Share — Semantic Layer (airlayer)

This directory contains the [airlayer](https://github.com/oxy-hq/airlayer) semantic layer for Aampe's data share tables. It provides reusable view definitions, saved queries, and motifs so you can query your Aampe data without writing raw SQL.

## Setup

1. Install airlayer (`cargo install airlayer` or grab a binary from the repo)
2. Edit `config.yml` with your warehouse connection details
3. Run `airlayer inspect` to see available views, dimensions, and measures

## Example CLI queries

**Message count and average reward lift by channel:**

```bash
airlayer query \
  --dimension aampe_message_events.channel \
  --measure aampe_message_events.message_count \
  --measure aampe_message_events.avg_reward_delta \
  -x
```

**Top 20 labels ranked by average propensity:**

```bash
airlayer query \
  --dimension aampe_contact_propensities.label_type \
  --dimension aampe_contact_propensities.label_name \
  --measure aampe_contact_propensities.avg_propensity \
  --measure aampe_contact_propensities.contact_count \
  --order aampe_contact_propensities.avg_propensity:desc \
  --limit 20 \
  -x
```

**Automated vs controlled messages by channel:**

```bash
airlayer query \
  --dimension aampe_message_events.messaging_type \
  --dimension aampe_message_events.channel \
  --measure aampe_message_events.message_count \
  --measure aampe_message_events.total_reward_delta \
  --measure aampe_message_events.avg_diversity_score \
  -x
```

**Trigger performance (automated messages only):**

```bash
airlayer query \
  --dimension aampe_message_events.trigger_name \
  --measure aampe_message_events.message_count \
  --measure aampe_message_events.avg_reward_delta \
  --filter aampe_message_events.messaging_type:equals:automated \
  --order aampe_message_events.message_count:desc \
  -x
```

**Cross-view join — label decisions ranked by volume with reward context:**

```bash
airlayer query \
  --dimension aampe_message_labels.action_set \
  --dimension aampe_message_labels.action_name \
  --dimension aampe_message_events.channel \
  --measure aampe_message_events.avg_reward_delta \
  --measure aampe_message_labels.label_decision_count \
  --filter aampe_message_events.messaging_type:equals:automated \
  --motif rank \
  --motif-param measure=aampe_message_labels.label_decision_count \
  -x
```

## Saved queries

Pre-built queries live in `queries/`. Run them by filepath:

```bash
# Compile to SQL (dry run)
airlayer query queries/weekly_channel_review.query.yml

# Execute against the database
airlayer query queries/weekly_channel_review.query.yml -x
```

See `airlayer inspect --queries` for the full list.

## Views

| View | Description |
|------|-------------|
| `aampe_contact_profiles` | One row per contact with propensity score arrays |
| `aampe_contact_propensities` | Flattened propensities — one row per contact/label type/label |
| `aampe_message_events` | One row per message sent with reward metrics |
| `aampe_message_labels` | Flattened label decisions with posterior mean and concentration |

Run `airlayer inspect` for the full list of dimensions and measures.
