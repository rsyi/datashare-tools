---
title: Label Insights
description: Label assignment frequency, agent confidence, and co-occurrence
---

```sql label_counts
select
  action_set as label_set,
  action_name as label,
  count(*) as assignments,
  round(avg(probability), 3) as avg_posterior_mean,
  round(avg(aggregated_signal), 1) as avg_concentration
from aampe.message_labels
where messaging_type = 'automated'
group by action_set, action_name
order by assignments desc
```

## Most Assigned Labels

<BarChart
  data={label_counts}
  x="label"
  y="assignments"
  series="label_set"
  title="Label Assignment Frequency"
/>

<DataTable data={label_counts} />

## Agent Confidence by Label Set

```sql confidence_by_set
select
  action_set as label_set,
  count(*) as assignments,
  round(avg(probability), 3) as avg_posterior_mean,
  round(avg(aggregated_signal), 1) as avg_concentration,
  round(min(probability), 3) as min_posterior_mean,
  round(max(probability), 3) as max_posterior_mean
from aampe.message_labels
where messaging_type = 'automated'
group by action_set
order by assignments desc
```

<DataTable data={confidence_by_set} />

## Posterior Mean Distribution

```sql posterior_dist
select
  action_set as label_set,
  round(probability, 1) as posterior_bucket,
  count(*) as assignments
from aampe.message_labels
where messaging_type = 'automated'
group by action_set, posterior_bucket
order by action_set, posterior_bucket
```

<BarChart
  data={posterior_dist}
  x="posterior_bucket"
  y="assignments"
  series="label_set"
  title="Distribution of Posterior Mean by Label Set"
/>

## Label Usage Over Time

```sql label_trend
select
  date_trunc('week', message_date::date) as week,
  action_set as label_set,
  action_name as label,
  count(*) as assignments,
  round(avg(probability), 3) as avg_posterior_mean
from aampe.message_labels
where messaging_type = 'automated'
group by week, action_set, action_name
order by week
```

```sql offering_trend
select * from ${label_trend} where label_set = 'Offering'
```

<LineChart
  data={offering_trend}
  x="week"
  y="assignments"
  series="label"
  title="Weekly Offering Label Assignments"
/>

## Label Reward Performance

```sql label_reward
select
  action_set as label_set,
  action_name as label,
  count(*) as messages,
  round(avg(probability), 3) as avg_posterior_mean,
  round(avg(reward_delta), 4) as avg_reward_delta
from aampe.message_labels
where messaging_type = 'automated'
group by action_set, action_name
having count(*) >= 10
order by avg_reward_delta desc
```

<DataTable data={label_reward} />
