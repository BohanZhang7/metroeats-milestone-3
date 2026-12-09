select
    'customer:' || dbt_scd_id as customer_key,
    customer_id, city, state, zip, loyalty_tier, signup_date,
    extract(year from signup_date)::integer as signup_year,
    dbt_valid_from as effective_at,
    dbt_valid_to as expiration_at,
    dbt_valid_to is null as is_current
from {{ ref('snap_customer') }}
union all
select 'customer:unknown', null, 'Unknown', 'Unknown', null, 'unknown',
       null, null, null, null, false
