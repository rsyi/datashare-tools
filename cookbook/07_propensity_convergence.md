# Propensity Convergence

Understand how strongly the agent has converged on label preferences for your contacts. When propensities are spread evenly across labels, the agent is still uncertain. When one label pulls ahead — exceeding 1.5x the uniform baseline — the agent has found a clear favorite.

## Contact distribution by primary value proposition

This query identifies each contact's top value proposition label, flags contacts where the agent has converged on a dominant preference, and shows how contacts are distributed.

```sql
-- BigQuery
WITH contact_props AS (
  SELECT
    contact_id,
    pvp.label_name,
    pvp.probability,
    COUNT(*) OVER (PARTITION BY contact_id) AS num_options,
    MAX(pvp.probability) OVER (PARTITION BY contact_id) AS max_prob
  FROM AAMPE_CONTACT_PROFILES,
    UNNEST(propensities_value_proposition) AS pvp
),

contact_primary AS (
  SELECT
    contact_id,
    label_name,
    probability,
    num_options,
    1.0 / num_options AS uniform_baseline,
    probability = max_prob AS is_top
  FROM contact_props
),

contact_labels AS (
  SELECT
    contact_id,
    CASE
      WHEN MAX(CASE WHEN is_top THEN probability END) > (1.0 / MAX(num_options)) * 1.5
      THEN MAX(CASE WHEN is_top THEN label_name END)
      ELSE 'no clear favorite'
    END AS primary_value_proposition
  FROM contact_primary
  GROUP BY contact_id
)

SELECT
  primary_value_proposition,
  COUNT(DISTINCT contact_id) AS contacts
FROM contact_labels
GROUP BY primary_value_proposition
ORDER BY contacts DESC;
```

## How to read the results

- Labels with high contact counts are the most common agent-learned preferences across your user base.
- **"no clear favorite"** means the agent hasn't yet converged — propensities are still relatively flat. This is expected for newer contacts or label sets with many options.
- The 1.5x threshold is a practical heuristic. A contact with 4 options has a uniform baseline of 0.25; a dominant label needs propensity > 0.375.

## Adapting for other label types

Replace `propensities_value_proposition` with any propensity array:

| Label type | Array column | Struct field for name |
|---|---|---|
| Offering | `propensities_offering` | `label_name` |
| Value proposition | `propensities_value_proposition` | `label_name` |
| Tone | `propensities_tone` | `label_name` |
| Timing | `propensities_timeframe` | `label_name` |
| Channel | `propensities_channel` | `channel_name` |

For channel, change `pvp.label_name` to `pvp.channel_name`.

## Convergence over all label types at once

If you've run the dbt package, the `aampe__contact_primary_labels` mart does this for all five label types in one table:

```sql
SELECT
  label_type,
  CASE WHEN is_dominant THEN primary_label_name ELSE 'no clear favorite' END AS primary_label,
  COUNT(*) AS contacts
FROM aampe__contact_primary_labels
GROUP BY label_type, primary_label
ORDER BY label_type, contacts DESC;
```

## Dialect variants

### Snowflake

```sql
WITH contact_props AS (
  SELECT
    CONTACT_ID,
    pvp.value:label_name::STRING AS label_name,
    pvp.value:probability::FLOAT AS probability,
    COUNT(*) OVER (PARTITION BY CONTACT_ID) AS num_options,
    MAX(pvp.value:probability::FLOAT) OVER (PARTITION BY CONTACT_ID) AS max_prob
  FROM AAMPE_CONTACT_PROFILES,
    LATERAL FLATTEN(input => PROPENSITIES_VALUE_PROPOSITION) AS pvp
),

contact_primary AS (
  SELECT
    CONTACT_ID,
    label_name,
    probability,
    num_options,
    1.0 / num_options AS uniform_baseline,
    probability = max_prob AS is_top
  FROM contact_props
),

contact_labels AS (
  SELECT
    CONTACT_ID,
    CASE
      WHEN MAX(CASE WHEN is_top THEN probability END) > (1.0 / MAX(num_options)) * 1.5
      THEN MAX(CASE WHEN is_top THEN label_name END)
      ELSE 'no clear favorite'
    END AS primary_value_proposition
  FROM contact_primary
  GROUP BY CONTACT_ID
)

SELECT
  primary_value_proposition,
  COUNT(DISTINCT CONTACT_ID) AS contacts
FROM contact_labels
GROUP BY primary_value_proposition
ORDER BY contacts DESC;
```

### Databricks

Same as BigQuery, replacing the UNNEST with LATERAL VIEW EXPLODE:

```sql
-- Replace the FROM clause in the first CTE:
FROM AAMPE_CONTACT_PROFILES
LATERAL VIEW EXPLODE(propensities_value_proposition) AS pvp
```
