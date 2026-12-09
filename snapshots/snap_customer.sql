{% snapshot snap_customer %}
{{ config(
    target_schema=target.schema ~ '_snapshots',
    unique_key='customer_id',
    strategy='check',
    check_cols=['city', 'state', 'zip', 'loyalty_tier']
) }}
select customer_id, city, state, zip, loyalty_tier, signup_date
from {{ ref('stg_customers') }}
{% endsnapshot %}
