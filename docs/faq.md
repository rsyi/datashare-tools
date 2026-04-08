# FAQ

---

### Why do propensities sum to 1.0?

Each propensity array represents a probability distribution over the labels in that dimension. The agent must choose exactly one label per dimension for each message, so the probabilities reflect relative preference and must sum to 1.0. A contact with `[0.6, 0.3, 0.1]` across three offering labels means the agent selects the first offering 60% of the time.

---

### What's the difference between `probability` and `aggregated_signal` in `copy_assignment`?

They use the **mean-concentration parameterization** of a Beta distribution:

- `probability` = posterior mean = α / (α + β). The agent's estimated success rate for this label-contact pair. Range 0–1.
- `aggregated_signal` = concentration = α + β. Total accumulated signal. Higher values mean the estimate is more certain.

Together they describe the agent's belief about how well a label works for a contact. These are **not** the same as the propensity probabilities in `AAMPE_CONTACT_PROFILES` (which are distributions over labels, not per-label confidence).

---

### How do I get the posterior mean?

The `probability` field **is** the posterior mean — no computation needed.

```sql
SELECT
  aampe_message_id,
  c.action_set,
  c.action_name,
  c.probability AS posterior_mean,
  c.aggregated_signal AS concentration
FROM AAMPE_MESSAGE_EVENTS,
  UNNEST(copy_assignment) AS c
```

If you need the underlying alpha and beta parameters: `alpha = probability * aggregated_signal`, `beta = (1 - probability) * aggregated_signal`.

---

### Why are some `copy_assignment` arrays empty?

Controlled messages (`messaging_type = 'controlled'`) bypass the agent's optimization. Since no agent decision was made, there are no assignment records. Empty copy assignments can also occur for messages where copy was fixed at the campaign level.

---

### What's the difference between `AAMPE_MESSAGE_EVENTS` and `AAMPE_MESSAGE_ATTEMPTS`?

`AAMPE_MESSAGE_ATTEMPTS` contains every message the system tried to send, including delivery failures. `AAMPE_MESSAGE_EVENTS` contains only successfully delivered messages with full assignment and reward data.

Use `AAMPE_MESSAGE_ATTEMPTS` to measure delivery rates. Use `AAMPE_MESSAGE_EVENTS` for performance analysis.

```sql
-- Delivery failure rate by channel
SELECT
  channel,
  COUNTIF(delivery_status = 'Failed') / COUNT(*) AS failure_rate
FROM AAMPE_MESSAGE_ATTEMPTS
GROUP BY channel
```

---

### How do I filter to only agent-optimized messages?

```sql
SELECT *
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
```

This excludes controlled (scheduled blast) messages. Always apply this filter when measuring agent performance.

---

### What does a negative `reward_delta` mean?

The message underperformed expectations. `reward_delta` is the change in the sum of event rewards after the message compared to before. A negative value means the user's event activity (weighted by event reward values) decreased relative to the pre-message baseline.

Negative deltas are normal in a learning system. The agent uses these outcomes to improve future decisions.

---

### What are `tags` used for?

Tags are metadata labels attached at the formula or campaign level. They are defined by Aampe or your team during setup. Common uses: grouping messages by business objective, campaign name, or product line.

```sql
-- Messages with a specific tag
SELECT *
FROM AAMPE_MESSAGE_EVENTS
WHERE 'promo_summer' IN UNNEST(tags)
```

---

### What's the `"no trigger"` value in `trigger_name`?

Messages can be sent in response to a trigger event (e.g., a user action) or proactively by the agent. When the message is not trigger-based, `trigger_name` is set to `"no trigger"` and `trigger_id` is still populated. Filter on `trigger_name != 'no trigger'` to isolate trigger-based messages.

---

### How often is `AAMPE_CONTACT_PROFILES` updated?

Contact profiles update **daily**. They reflect the agent's latest beliefs based on all signal collected through the previous day. Treat the table as a daily snapshot rather than a time series. For historical propensity data, use the `copy_assignment` fields in `AAMPE_MESSAGE_EVENTS`, which are frozen at decision time.

---

### What are labels?

Labels are conceptual tags that describe message characteristics — things like tone, offering, value proposition, and call-to-action. Each message is tagged with labels across multiple dimensions. Aampe agents learn which label *combinations* work best for each individual contact, rather than reasoning about raw message text. The label dimensions appear in two places: as propensity arrays in `AAMPE_CONTACT_PROFILES` and as `copy_assignment` elements in `AAMPE_MESSAGE_EVENTS`.

---

### Does each contact have their own agent?

Yes. Aampe creates a dedicated AI agent per contact. Each agent learns exclusively from its contact's behavior and makes independent decisions about content, timing, and channel. This is why `copy_assignment` parameters differ across contacts — each agent has its own Beta posterior beliefs. The agents are lightweight causal-inference models (not LLMs) that use Thompson sampling for decision-making.

---

### How does the agent decide which labels to use?

The agent uses Thompson sampling. For each label in a given dimension (e.g., each offering option), the agent maintains a Beta(alpha, beta) distribution representing its belief about that label's effectiveness. At decision time, it draws a random sample from each label's distribution and picks the label with the highest draw. This naturally balances trying proven labels (exploitation) with testing uncertain ones (exploration). As the agent accumulates more signal, the distributions narrow and decisions become more confident.

---

### What does a high `aggregated_signal` mean?

A high `aggregated_signal` (concentration = α + β) means the agent has accumulated a lot of signal for that label-contact pair. The `probability` (posterior mean) is more certain. A low value means the agent is still uncertain — the posterior mean may look reasonable, but the agent is less confident and more likely to explore alternatives via Thompson sampling.
