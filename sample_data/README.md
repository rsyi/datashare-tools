# Sample Data: B-Tangs BBQ

Synthetic data from a fictional online sauce company called **B-Tangs BBQ**, which uses Aampe to personalize its customer touchpoints. Use this to explore the data share schema, test cookbook queries, and build dashboards without needing warehouse credentials.

## About B-Tangs BBQ

B-Tangs sells 38 varieties of organic bbq and hot sauce, entirely online. Every bottle is small-batch pressed at the time of ordering, with free delivery on all orders. Aampe sits on top as a personalization layer, deciding **what** to message each customer, **when** to send it, and **which channel** (push, email, or SMS) to use.

The data captures a small subset of the following: Aampe attempts to send messages, some are delivered, some fail, customers engage (or don't), and the system learns from the outcomes.

### Customers

1K sample contacts across US timezones. About 20% of customers account for 80% of all activity — a realistic power-law engagement distribution.

### Messages

Aampe runs 25 messaging formulas — things like "Cart Abandonment Nudge," "Weekly Sauce Drop," "Restock Your Favorite," and "New Sauce Launch." Each time a formula fires, Aampe uses Thompson sampling to personalize the message across five label dimensions. The sauce offering dimension covers six flavor profiles: Smoky & Chipotle, Fruity & Tropical, Carolina Reaper, Garlic & Herb, Fermented & Funky, and Everyday Mild.

About half of messages are successfully delivered; the rest fail for realistic reasons (expired push tokens, bounced emails, carrier filtering).

### Events

The event stream contains both Aampe message interaction events (`aampe_sent`, `aampe_email_opened`, `aampe_clicked`, `aampe_dismissed`, `aampe_email_unsubscribe`) and site events (`site_visit`, `search`, `view_product`, `add_to_cart`, `place_order`, etc.). Each event carries typed JSON metadata (search queries, order totals, sauce names, ratings).

### Propensity profiles

For each customer, Aampe maintains probability distributions over label preferences — which value propositions resonate, which sauce categories they favor, what tone works best, which channel they respond to, and what time of week they're most reachable. Probabilities sum to 1.0 within each dimension.

## Files

| File | Maps to | Rows |
|---|---|---|
| `aampe_message_events.parquet` | `AAMPE_MESSAGE_EVENTS` | ~6K |
| `aampe_message_attempts.parquet` | `AAMPE_MESSAGE_ATTEMPTS` | ~10K |
| `aampe_contact_profiles.parquet` | `AAMPE_CONTACT_PROFILES` | ~1K |
| `aampe_contact_events_partial.parquet` | `AAMPE_CONTACT_EVENTS_PARTIAL` | ~10K |

Column names and types in these files may use internal naming conventions. See [`docs/schema_reference.md`](../docs/schema_reference.md) for the public column definitions and data dictionary.

## Quick start with DuckDB

Install DuckDB (`brew install duckdb` or [duckdb.org](https://duckdb.org)), then:

```bash
cd sample_data
duckdb
```

```sql
-- Load all tables
CREATE TABLE aampe_message_events AS SELECT * FROM 'aampe_message_events.parquet';
CREATE TABLE aampe_message_attempts AS SELECT * FROM 'aampe_message_attempts.parquet';
CREATE TABLE aampe_contact_profiles AS SELECT * FROM 'aampe_contact_profiles.parquet';
CREATE TABLE aampe_contact_events_partial AS SELECT * FROM 'aampe_contact_events_partial.parquet';

-- Check what's there
SELECT table_name, estimated_size FROM duckdb_tables();

-- Try a cookbook query
SELECT channel, COUNT(*) AS messages, AVG(reward_delta) AS avg_lift
FROM aampe_message_events
GROUP BY channel
ORDER BY avg_lift DESC;
```

Or use the init script to load everything at once:

```bash
duckdb < duckdb_init.sql
```

## Quick start with Python

```python
import pandas as pd

events = pd.read_parquet("aampe_message_events.parquet")
profiles = pd.read_parquet("aampe_contact_profiles.parquet")

print(events.columns.tolist())
print(events.shape)
```
