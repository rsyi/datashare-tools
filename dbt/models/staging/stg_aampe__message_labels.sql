SELECT
    src.aampe_message_id,
    src.contact_id,
    src.message_date,

    {% if target.type == 'snowflake' %}
    label.value:action_set_family::STRING AS action_set_family,
    label.value:action_set::STRING AS action_set,
    label.value:action_name::STRING AS action_name,
    label.value:probability::FLOAT AS posterior_mean,
    label.value:aggregated_signal::FLOAT AS concentration
    {% else %}
    label.action_set_family,
    label.action_set,
    label.action_name,
    label.probability AS posterior_mean,
    label.aggregated_signal AS concentration
    {% endif %}

FROM {{ source('aampe', 'AAMPE_MESSAGE_EVENTS') }} AS src,
    {{ unnest_copy_assignment('src.copy_assignment', 'label') }}
