---
title: Reward Performance
description: Reward lift trends, by channel, by formula, agent vs controlled
---

```sql overall_reward
select
  round(avg(reward_delta), 4) as avg_delta,
  round(avg(reward_baseline), 4) as avg_baseline,
  round(sum(reward_delta), 2) as total_delta
from aampe.message_events
where messaging_type = 'automated'
```

<BigValue data={overall_reward} value="avg_delta" title="Avg Reward Delta (Automated)" />
<BigValue data={overall_reward} value="avg_baseline" title="Avg Reward Baseline" />
<BigValue data={overall_reward} value="total_delta" title="Total Reward Lift" />

## Reward Trend Over Time

```sql reward_by_week
select
  date_trunc('week', message_date::date) as week,
  messaging_type,
  count(*) as messages,
  round(avg(reward_delta), 4) as avg_reward_delta
from aampe.message_events
group by week, messaging_type
order by week
```

<LineChart
  data={reward_by_week}
  x="week"
  y="avg_reward_delta"
  series="messaging_type"
  title="Weekly Average Reward Delta"
/>

## Reward by Channel

```sql reward_by_channel
select
  channel,
  messaging_type,
  count(*) as messages,
  round(avg(reward_delta), 4) as avg_reward_delta,
  round(sum(reward_delta), 2) as total_reward_delta,
  round(avg(reward_baseline), 4) as avg_baseline
from aampe.message_events
group by channel, messaging_type
order by channel, messaging_type
```

<BarChart
  data={reward_by_channel}
  x="channel"
  y="avg_reward_delta"
  series="messaging_type"
  title="Average Reward Delta by Channel"
/>

<DataTable data={reward_by_channel} />

## Reward by Formula (Automated Only)

```sql reward_by_formula
select
  message_formula_name,
  count(*) as messages,
  round(avg(reward_delta), 4) as avg_reward_delta,
  round(sum(reward_delta), 2) as total_reward_delta,
  round(avg(reward_baseline), 4) as avg_baseline
from aampe.message_events
where messaging_type = 'automated'
group by message_formula_name
order by avg_reward_delta desc
```

<BarChart
  data={reward_by_formula}
  x="message_formula_name"
  y="avg_reward_delta"
  title="Average Reward Delta by Formula"
  swapXY=true
/>

## Reward Distribution

```sql reward_distribution
select
  round(reward_delta, 1) as reward_bucket,
  count(*) as messages
from aampe.message_events
where messaging_type = 'automated'
group by reward_bucket
order by reward_bucket
```

<BarChart
  data={reward_distribution}
  x="reward_bucket"
  y="messages"
  title="Distribution of Reward Delta (Automated Messages)"
/>
