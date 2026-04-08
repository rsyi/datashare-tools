# Top Contacts by Propensity

Find contacts with the highest propensity for a specific offering or value proposition. This is useful for building targeted cohorts — for example, identifying users most likely to respond to a particular product or message framing.

## Top contacts by offering propensity

```sql
-- BigQuery
SELECT
  cp.contact_id,
  o.label_name  AS offering,
  o.probability
FROM AAMPE_CONTACT_PROFILES AS cp,
     UNNEST(cp.propensities_offering) AS o
WHERE o.label_name = 'your_offering_here'
ORDER BY o.probability DESC
LIMIT 100;
```

Replace `'your_offering_here'` with the offering label you want to target. To see all available offering labels first, run:

```sql
-- BigQuery
SELECT DISTINCT o.label_name
FROM AAMPE_CONTACT_PROFILES AS cp,
     UNNEST(cp.propensities_offering) AS o
ORDER BY o.label_name;
```

## Top contacts by value proposition propensity

The same pattern works for value propositions:

```sql
-- BigQuery
SELECT
  cp.contact_id,
  vp.label_name  AS value_proposition,
  vp.probability
FROM AAMPE_CONTACT_PROFILES AS cp,
     UNNEST(cp.propensities_value_proposition) AS vp
WHERE vp.label_name = 'your_value_prop_here'
ORDER BY vp.probability DESC
LIMIT 100;
```

## Output

| Column | Description |
|--------|-------------|
| `contact_id` | The contact identifier. |
| `offering` / `value_proposition` | The label you filtered on. |
| `probability` | Propensity score (0 to 1). Higher means the agent estimates this contact is more responsive to this label. Probabilities within each label set sum to 1.0 across all labels for a given contact. |

## Dialect Variants

### Snowflake

```sql
SELECT
  cp.CONTACT_ID,
  elem.value:label_name::STRING  AS offering,
  elem.value:probability::FLOAT  AS probability
FROM AAMPE_CONTACT_PROFILES AS cp,
     LATERAL FLATTEN(input => cp.PROPENSITIES_OFFERING) AS elem
WHERE elem.value:label_name::STRING = 'your_offering_here'
ORDER BY probability DESC
LIMIT 100;
```

### Databricks

```sql
SELECT
  cp.contact_id,
  o.label_name  AS offering,
  o.probability
FROM AAMPE_CONTACT_PROFILES AS cp
LATERAL VIEW EXPLODE(cp.propensities_offering) AS o
WHERE o.label_name = 'your_offering_here'
ORDER BY o.probability DESC
LIMIT 100;
```
