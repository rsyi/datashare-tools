# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Repo Is

`aampe/datashare-tools` — a public companion repo for Aampe's data share product. Customers who receive Aampe data (via Snowflake, BigQuery, or Databricks shares) use this repo for semantic layer definitions, dbt models, SQL cookbook recipes, agent context files, and dashboard templates.

This is a developer/analyst enablement resource, not a product. The audience is customer analysts, data engineers, and AI coding agents.

## Architecture

```
docs/              Schema reference, domain concepts, FAQ (source of truth)
dbt/               dbt package — staging models flatten nested structs, marts provide aggregations
  models/staging/  stg_aampe__* models + _stg_aampe__sources.yml (customer edits this one file)
  models/marts/    aampe__* models
  macros/          Cross-dialect unnest macros (BigQuery/Snowflake/Databricks)
airlayer/          Semantic layer definitions (.view.yml files), motifs, saved queries
cookbook/           Numbered SQL recipes — BigQuery primary, Snowflake/Databricks variants
hex/guides/        Markdown guides for Hex agent workspace context
snowflake/         Cortex Analyst semantic model YAML + sample questions
AGENTS.md          Agent context for coding agents (Cursor, Copilot, etc.)
llms.txt           Condensed machine-readable schema + concepts
```

## Data Share Tables

Four shared tables. Customers materialize these in their own database/schema.

**`AAMPE_CONTACT_PROFILES`** — One row per contact. Updated daily. Contains propensity score arrays for offerings, value propositions, tone, timing, and channel. Propensities within a label set sum to 1.0.

**`AAMPE_MESSAGE_EVENTS`** — One row per delivered message. Key fields:
- `copy_assignment`: ARRAY<STRUCT> of label decisions using mean-concentration Beta parameterization. `probability` = posterior mean (α/(α+β)), `aggregated_signal` = concentration (α+β). The `probability` field IS the posterior mean — no computation needed.
- `messaging_type`: `"automated"` (agent-decided) vs `"controlled"` (scheduled blast).
- `reward_baseline` / `reward_delta`: sum of event rewards before vs incremental lift after.
- `timing_label_assigned`: STRUCT with timing decision details.
- `message_content`: STRUCT<title, body>.

**`AAMPE_MESSAGE_ATTEMPTS`** — One row per queued message (includes failures). Has `delivery_status` ("Delivered" / "Failed"). Use for delivery rate analysis.

**`AAMPE_CONTACT_EVENTS_PARTIAL`** — One row per Aampe-specific contact event (aampe_* prefix). Has `event_name`, `event_timestamp`, and JSON `metadata`.

## Key Domain Concepts

- **Per-user agents**: Each contact has a dedicated AI agent (lightweight causal-inference model, not an LLM) that learns from individual behavior.
- **Labels**: Conceptual tags on messages (offering, value proposition, tone, etc.). Agents learn which label *combinations* work per contact.
- **Thompson sampling**: Agents use Beta distributions to balance exploration (trying uncertain labels) vs exploitation (using proven ones). The `copy_assignment` fields expose these posteriors.
- **Reward**: Sum of event rewards (events classified as positive/negative/irrelevant). `reward_delta` = change in event reward sum after the message.

## Development

### dbt

```bash
cd dbt
# Customer edits models/staging/_stg_aampe__sources.yml with their database/schema
dbt compile  # validates SQL generation
dbt run      # materializes models
```

Models use `target.type` dispatch macros (`unnest_copy_assignment`, `unnest_propensities`) for BigQuery/Snowflake/Databricks compatibility.

### Source of truth

`docs/schema_reference.md` is the single source of truth for column descriptions. dbt schema YMLs and all other docs must match its language.

### SQL in cookbook and guides

All example SQL uses bare table names (e.g., `AAMPE_MESSAGE_EVENTS`). Customers set their default schema or qualify with their own database/schema prefix. Never use internal table names (`analytics_*`) or `customer_id` placeholders — those are Aampe-internal.

## Naming Conventions

- dbt staging models: `stg_aampe__` prefix
- dbt mart models: `aampe__` prefix
- Cookbook files: numbered snake_case (`01_top_users_by_propensity.md`)
- Airlayer base views: match raw table names; flattened views use descriptive names

## Authoring Guidelines

- Direct, concise, technically precise. No marketing language.
- Assume the reader is a competent analyst unfamiliar with Aampe's domain.
- All example SQL must be copy-pasteable and correct.
- Do not include: Aampe internal architecture, customer names/real data, pricing, or anything requiring updates when Aampe ships new features.
