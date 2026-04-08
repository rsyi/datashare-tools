select
  me.aampe_message_id,
  me.contact_id,
  me.message_date,
  me.messaging_type,
  me.channel,
  me.reward_delta,
  me.message_formula_name,
  unnest.action_set_family,
  unnest.action_set,
  unnest.action_name,
  unnest.probability,
  unnest.aggregated_signal
from read_parquet('../sample_data/aampe_message_events.parquet') me,
  unnest(me.copy_assignment)
