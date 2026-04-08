---
title: Contact Engagement
description: Propensity distributions, messaging cadence, and post-message events
---

```sql contact_count
select count(distinct contact_id) as total from aampe.contact_profiles
```

```sql contacts_with_messages
select count(distinct contact_id) as total from aampe.message_events
```

```sql contacts_with_events
select count(distinct contact_id) as total from aampe.contact_events
```

<BigValue data={contact_count} value="total" title="Contacts in Profiles" />
<BigValue data={contacts_with_messages} value="total" title="Contacts with Messages" />
<BigValue data={contacts_with_events} value="total" title="Contacts with Events" />

## Messaging Cadence

```sql cadence
select
  contact_id,
  count(*) as messages,
  count(distinct channel) as channels_used,
  min(message_date) as first_message,
  max(message_date) as last_message
from aampe.message_events
where messaging_type = 'automated'
group by contact_id
```

```sql cadence_dist
select
  case
    when messages = 1 then '1'
    when messages between 2 and 5 then '2-5'
    when messages between 6 and 15 then '6-15'
    when messages between 16 and 30 then '16-30'
    else '30+'
  end as message_bucket,
  count(*) as contacts
from ${cadence}
group by message_bucket
order by min(messages)
```

<BarChart
  data={cadence_dist}
  x="message_bucket"
  y="contacts"
  title="Contacts by Message Count"
/>

## Event Activity

```sql event_types
select
  event_name,
  count(*) as occurrences,
  count(distinct contact_id) as contacts
from aampe.contact_events
group by event_name
order by occurrences desc
```

<BarChart
  data={event_types}
  x="event_name"
  y="occurrences"
  title="Event Volume by Type"
  swapXY=true
/>

<DataTable data={event_types} />

## Events Over Time

```sql events_by_day
select
  event_date as day,
  count(*) as events
from aampe.contact_events
group by event_date
order by event_date
```

<LineChart
  data={events_by_day}
  x="day"
  y="events"
  title="Daily Event Volume"
/>

## Top Offering Propensities

```sql offering_propensities
select
  offering,
  count(distinct contact_id) as contacts,
  round(avg(propensity), 3) as avg_propensity
from aampe.contact_profiles
where label_type = 'offering'
  and propensity > 0.3
group by offering
order by contacts desc
```

<BarChart
  data={offering_propensities}
  x="offering"
  y="contacts"
  title="Contacts with Strong Offering Propensity (> 0.3)"
/>

## Channel Propensities

```sql channel_propensities
select
  offering as channel_name,
  count(distinct contact_id) as contacts,
  round(avg(propensity), 3) as avg_propensity
from aampe.contact_profiles
where label_type = 'channel'
group by offering
order by avg_propensity desc
```

<BarChart
  data={channel_propensities}
  x="channel_name"
  y="avg_propensity"
  title="Average Channel Propensity"
/>

<DataTable data={channel_propensities} />
