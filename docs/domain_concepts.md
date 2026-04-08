# Domain Concepts

Key concepts for working with Aampe data share tables. Read this before writing queries.

---

## Agents and Labels

Aampe creates a dedicated AI agent for each contact. These are not LLMs — they are lightweight causal-inference models that learn exclusively from each individual's behavior. Every agent independently optimizes four dimensions for its contact: **content** (which labels to use), **timing** (when to send), **frequency**, and **channel** (how to deliver).

**Labels** are conceptual tags that describe message characteristics — things like tone, offering, value proposition, and urgency level. Rather than reasoning about raw message text, agents learn which label *combinations* drive engagement for their specific contact. For example, one user might respond to `[urgent, discount, shop_now, evening]` while another prefers `[educational, new_feature, learn_more, morning]`.

The agent continuously cycles through: observe behavior → make a decision → deliver a message → measure the outcome → update beliefs. The data share tables expose these decisions and outcomes.

---

## Propensities

The `AAMPE_CONTACT_PROFILES` table contains propensity arrays that represent each contact's agent's current best estimate of which labels to assign across five dimensions:

| Dimension | Column | Description |
|---|---|---|
| Offering | `propensities_offering` | What product or promotion to feature |
| Value proposition | `propensities_value_proposition` | What benefit to emphasize |
| Tone | `propensities_tone` | Communication style |
| Timing | `propensities_timeframe` | When to send |
| Channel | `propensities_channel` | How to reach the contact |

Each array contains one element per label in that dimension. The `probability` values within each array always sum to 1.0 -- they form a probability distribution over the available labels.

A high probability for a label means the contact's agent has learned that selecting that label tends to produce better outcomes. The probabilities update daily as the agent collects more signal from message interactions.

### Example: finding each contact's top offering

```sql
SELECT
  contact_id,
  offering.label_name AS top_offering,
  offering.probability
FROM AAMPE_CONTACT_PROFILES,
  UNNEST(propensities_offering) AS offering
QUALIFY ROW_NUMBER() OVER (PARTITION BY contact_id ORDER BY offering.probability DESC) = 1
```

---

## Copy Assignment and Beta Posteriors

The `copy_assignment` array in `AAMPE_MESSAGE_EVENTS` records every label decision the agent made when composing a message. Each element represents one copy dimension (e.g., which offering, which value proposition, which tone).

### The hierarchy

- **`action_set_family`** — Always `"copy"` for content decisions.
- **`action_set`** — The label set (e.g., `"offering"`, `"value_proposition"`, `"tone"`).
- **`action_name`** — The specific label the agent chose (e.g., `"Food"`, `"Discount"`).

### Mean-concentration parameterization

Each element carries two fields that use the **mean-concentration parameterization** of a Beta distribution:

- **`probability`** = posterior mean = α / (α + β). The agent's current estimated success rate for this label-contact pair.
- **`aggregated_signal`** = concentration = α + β. The total accumulated signal. Higher values mean the estimate is more certain.

These are **snapshotted at the moment the decision was made**. They reflect the agent's belief about that label for that contact at that point in time.

No computation is needed to get the posterior mean — `probability` already is the posterior mean. The `aggregated_signal` (concentration) tells you how confident the agent is: a posterior mean of 0.7 with concentration 10 is far less certain than a posterior mean of 0.7 with concentration 1000.

### Thompson sampling (explore vs. exploit)

Aampe agents use Thompson sampling to select labels. For each label option, the agent draws a random sample from the label's Beta distribution and picks the label with the highest draw. This naturally balances exploration and exploitation: labels with high posterior means get selected often (exploit), but uncertain labels with low concentration still have wide distributions and a chance of being selected (explore). As the agent collects more signal and concentration grows, the distributions narrow and the agent exploits proven winners more often.

### Working with the parameters in SQL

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

A posterior mean close to 1.0 means the agent is confident this label works well for this contact. A value near 0.5 with low concentration indicates uncertainty (little data). You can recover the underlying alpha and beta if needed:

```
alpha = probability * aggregated_signal
beta  = (1 - probability) * aggregated_signal
```

### Decision-time snapshots

These values are frozen at decision time. They do not update retroactively. This makes them useful for analyzing how the agent's beliefs evolved over time for a given contact.

---

## Reward

Aampe evaluates messages by measuring changes in user event activity. Every event type in your system is classified as positive (e.g., app opens, purchases), negative (e.g., unsubscribes), or irrelevant (e.g., system-generated), and each carries a numeric reward value. Non-target events receive partial credit based on how often they precede customer-defined target events.

The reward for a message is the **sum of event rewards** observed in a time window after the message, compared to the sum before it.

Two fields on `AAMPE_MESSAGE_EVENTS` capture this:

- **`reward_baseline`** — Sum of event rewards before the message was sent. This is the expected reward level assuming no message intervention.
- **`reward_delta`** — The incremental lift: `(sum of event rewards after) - (sum of event rewards before)`. How much the user's event activity changed following the message.

### Interpreting values

| `reward_delta` | Meaning |
|---|---|
| Positive | Message outperformed expectations. It generated incremental value. |
| Zero | Message performed at baseline. No incremental effect detected. |
| Negative | Message underperformed expectations. The outcome was worse than doing nothing. |

### Example: average reward delta by channel

```sql
SELECT
  channel,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_reward_delta,
  AVG(reward_baseline) AS avg_baseline
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY channel
ORDER BY avg_reward_delta DESC
```

---

## Messaging Type

The `messaging_type` field distinguishes two categories of messages:

- **`"automated"`** — The Aampe agent chose the content, timing, and channel. These messages are optimized per-contact.
- **`"controlled"`** — A scheduled blast or campaign that bypasses agent optimization. The same content is sent to all recipients.

### Implications for analysis

Controlled messages serve as a comparison group. When measuring the value of agent optimization, compare automated messages against controlled messages sent to similar audiences.

Always filter by `messaging_type` when analyzing agent performance:

```sql
-- Agent-optimized messages only
SELECT *
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
```

Mixing automated and controlled messages without filtering will dilute or distort performance metrics.

---

## Timing Labels

The `timing_label_assigned` struct in `AAMPE_MESSAGE_EVENTS` records which timing window the agent selected for a message. Timing windows are discrete time-of-day segments (e.g., "morning", "afternoon", "evening").

The agent learns each contact's preferred timing windows through the same Bayesian optimization process that drives copy decisions. The `score` field reflects the agent's confidence in the chosen window.

```sql
SELECT
  timing_label_assigned.label_name AS timing_window,
  COUNT(*) AS messages,
  AVG(reward_delta) AS avg_reward_delta
FROM AAMPE_MESSAGE_EVENTS
WHERE messaging_type = 'automated'
GROUP BY timing_window
ORDER BY avg_reward_delta DESC
```

---

## Diversity Score

The `message_diversity_score` field on `AAMPE_MESSAGE_EVENTS` measures how different a message is from recent messages sent to the same contact with the same labels. This prevents the agent from repeatedly sending identical-feeling messages.

- **Higher score** = more linguistically diverse compared to recent messages.
- **Lower score** = more similar to recent messages.

The agent uses diversity as a factor in message selection to maintain engagement and avoid fatigue.

---

## Message Attempts vs. Message Events

The two message tables serve different purposes:

| Table | Scope | Use when |
|---|---|---|
| `AAMPE_MESSAGE_EVENTS` | Successfully delivered messages only | Analyzing performance, reward, copy decisions |
| `AAMPE_MESSAGE_ATTEMPTS` | All queued messages, including failures | Measuring delivery rates, diagnosing failures |

`AAMPE_MESSAGE_ATTEMPTS` includes a `delivery_status` field (`"Delivered"` or `"Failed"`). Messages with `delivery_status = 'Delivered'` will have corresponding rows in `AAMPE_MESSAGE_EVENTS`.

`AAMPE_MESSAGE_EVENTS` contains richer data: reward metrics, full copy assignment details, timing assignments, and diversity scores. If you only care about delivered messages and their outcomes, use `AAMPE_MESSAGE_EVENTS`.

### Delivery rate example

```sql
SELECT
  channel,
  COUNT(*) AS attempts,
  COUNTIF(delivery_status = 'Delivered') AS delivered,
  COUNTIF(delivery_status = 'Delivered') / COUNT(*) AS delivery_rate
FROM AAMPE_MESSAGE_ATTEMPTS
GROUP BY channel
```
