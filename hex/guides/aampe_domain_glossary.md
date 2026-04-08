# Aampe Domain Glossary

Key terms and concepts for working with Aampe data share tables.

## Propensity

A probability score (0 to 1) representing how likely the Aampe agent is to select a given label for a contact. Propensities within each label set (offering, value proposition, tone, timing, channel) sum to 1.0. Found in `AAMPE_CONTACT_PROFILES` as propensity arrays.

## Label Set

A category of labels the agent chooses from. There are five label sets:
- **Offering** — what product or service to highlight
- **Value Proposition** — what benefit to emphasize
- **Tone** — communication style (e.g., urgent, casual, informative)
- **Timing** — when to send (time window)
- **Channel** — how to deliver (push, email, sms)

## Copy Assignment

The set of label decisions made for a specific message. Stored in `AAMPE_MESSAGE_EVENTS.copy_assignment` as an array where each element represents one label dimension. Each element contains Beta posterior parameters.

## Posterior Mean

The agent's estimated success rate for a label-contact pair. In `copy_assignment`, the `probability` field **is** the posterior mean — no computation needed. It equals α / (α + β) in the underlying Beta distribution. A value near 1.0 = strong confidence the label works. Near 0.5 with low concentration = uncertain.

## Probability (posterior mean)

The `probability` field in `copy_assignment`. This is the posterior mean of a Beta distribution — the agent's estimated success rate for this label-contact pair. Range 0–1.

## Aggregated Signal (concentration)

The `aggregated_signal` field in `copy_assignment`. This is the concentration (α + β) of the Beta distribution — total accumulated signal. Higher values mean the posterior mean is more certain. To recover the underlying alpha and beta: `alpha = probability * aggregated_signal`, `beta = (1 - probability) * aggregated_signal`.

## Decision-Time Snapshot

The alpha/beta values in `copy_assignment` are captured at the moment the agent made its decision, not updated retroactively. They reflect what the agent knew at that point.

## Reward Baseline

`reward_baseline` in `AAMPE_MESSAGE_EVENTS`. The expected reward if no message were sent. This is the counterfactual the agent is compared against.

## Reward Delta

`reward_delta` in `AAMPE_MESSAGE_EVENTS`. The incremental lift from sending the message: `signal_after - signal_before`. Positive values mean the message outperformed the no-message expectation.

## Messaging Type

- **Automated** — the agent selected content, timing, and channel per-contact. This is the optimized path.
- **Controlled** — a scheduled blast sent to all recipients with the same content, bypassing agent optimization. Use controlled messages as a comparison group when evaluating agent performance.

## Diversity Score

`message_diversity_score` in `AAMPE_MESSAGE_EVENTS`. Measures how different a message is from recent messages sent with the same labels. Higher values mean more linguistic variety. Prevents repetitive messaging.

## Formula

A message template defined in the Aampe composer. Identified by `message_formula_id` (numeric) and `message_formula_name` (human-readable). A formula produces messages with specific content structure.

## Trigger

A condition that initiated the message send. `trigger_name` is "no trigger" for messages not initiated by a specific event. `trigger_id` is always present.

## Message Attempts vs. Message Events

- **AAMPE_MESSAGE_ATTEMPTS** — every queued message, including those that failed delivery. Has `delivery_status` ("Delivered" or "Failed").
- **AAMPE_MESSAGE_EVENTS** — only successfully delivered messages. Has full assignment data (copy, timing, channel decisions) and reward metrics.

## Contact Events

`AAMPE_CONTACT_EVENTS_PARTIAL` contains only Aampe-specific events (those with an `aampe_` prefix in `event_name`). The `metadata` field is a JSON string with event-specific details.

## Action Set Family

Always "copy" in `copy_assignment`. Indicates these are copy/content decisions (as opposed to channel or timing decisions which are tracked separately).

## Action Set

The label group within copy assignment. Values include "offering", "value_proposition", "tone", etc. Maps to the label sets defined in the Aampe system.

## Action Name

The specific label chosen within an action set. For example, if `action_set` is "offering", `action_name` might be "Food" or "Travel".

## Tags

Metadata tags from the formula and campaign configuration. Found in `AAMPE_MESSAGE_EVENTS.tags` and `AAMPE_MESSAGE_ATTEMPTS.tags` as `ARRAY<STRING>`.
