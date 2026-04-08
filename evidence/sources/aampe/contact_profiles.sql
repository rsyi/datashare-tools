select contact_id, unnest.label_name as offering, unnest.probability as propensity, 'offering' as label_type
from read_parquet('../sample_data/aampe_contact_profiles.parquet') p, unnest(p.propensities_offering)
union all
select contact_id, unnest.label_name, unnest.probability, 'value_proposition'
from read_parquet('../sample_data/aampe_contact_profiles.parquet') p, unnest(p.propensities_value_proposition)
union all
select contact_id, unnest.label_name, unnest.probability, 'tone'
from read_parquet('../sample_data/aampe_contact_profiles.parquet') p, unnest(p.propensities_tone)
union all
select contact_id, unnest.timeframe as label_name, unnest.propensity_score as propensity, 'timing'
from read_parquet('../sample_data/aampe_contact_profiles.parquet') p, unnest(p.propensities_timeframe)
union all
select contact_id, unnest.channel, unnest.propensity_score, 'channel'
from read_parquet('../sample_data/aampe_contact_profiles.parquet') p, unnest(p.propensities_channel)
