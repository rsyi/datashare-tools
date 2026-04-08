---
title: B-Tangs Sauce Co — Message Overview
description: Overview of message volume, channels, and delivery
---

```sql total_messages
select count(*) as total from aampe.message_events
```

```sql total_contacts
select count(distinct contact_id) as total from aampe.message_events
```

```sql total_attempts
select count(*) as total from aampe.message_attempts
```

```sql delivery_rate
select
  round(sum(case when delivery_status = 'Delivered' then 1 else 0 end) * 100.0 / count(*), 1) as rate
from aampe.message_attempts
```

<BigValue data={total_messages} value="total" title="Delivered Messages" />
<BigValue data={total_contacts} value="total" title="Contacts Reached" />
<BigValue data={total_attempts} value="total" title="Message Attempts" />
<BigValue data={delivery_rate} value="rate" title="Delivery Rate (%)" />

## Messages Over Time

```sql messages_by_day
select
  message_date as day,
  messaging_type,
  count(*) as messages
from aampe.message_events
group by message_date, messaging_type
order by message_date
```

<BarChart
  data={messages_by_day}
  x="day"
  y="messages"
  series="messaging_type"
  title="Daily Message Volume by Type"
/>

## Channel Mix

```sql channel_summary
select
  channel,
  count(*) as messages,
  round(avg(reward_delta), 4) as avg_reward_delta,
  round(avg(message_diversity_score), 3) as avg_diversity
from aampe.message_events
group by channel
order by messages desc
```

<BarChart
  data={channel_summary}
  x="channel"
  y="messages"
  title="Messages by Channel"
/>

<DataTable data={channel_summary} />

## Automated vs Controlled

```sql messaging_type_summary
select
  messaging_type,
  count(*) as messages,
  count(distinct contact_id) as contacts,
  round(avg(reward_delta), 4) as avg_reward_delta,
  round(avg(message_diversity_score), 3) as avg_diversity
from aampe.message_events
group by messaging_type
```

<DataTable data={messaging_type_summary} />

## Delivery Status by Channel

```sql delivery_by_channel
select
  channel,
  delivery_status,
  count(*) as attempts
from aampe.message_attempts
group by channel, delivery_status
order by channel, delivery_status
```

<BarChart
  data={delivery_by_channel}
  x="channel"
  y="attempts"
  series="delivery_status"
  title="Delivery Outcomes by Channel"
/>

## Top Formulas

```sql top_formulas
select
  message_formula_name,
  count(*) as messages,
  round(avg(reward_delta), 4) as avg_reward_delta,
  count(distinct contact_id) as contacts
from aampe.message_events
where messaging_type = 'automated'
group by message_formula_name
order by messages desc
limit 15
```

<DataTable data={top_formulas} />
