SELECT
    contact_id,
    propensities_offering,
    propensities_value_proposition,
    propensities_tone,
    propensities_timeframe,
    propensities_channel

FROM {{ source('aampe', 'AAMPE_CONTACT_PROFILES') }}
