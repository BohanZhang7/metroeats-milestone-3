select
    cast(nullif(trim(cast(customer_id as varchar)), '') as bigint) as customer_id,
    nullif(trim(cast(city as varchar)), '') as city,
    nullif(trim(cast(state as varchar)), '') as state,
    nullif(trim(cast(zip as varchar)), '') as zip,
    lower(nullif(trim(cast(loyalty_tier as varchar)), '')) as loyalty_tier,
    cast(nullif(trim(cast(signup_date as varchar)), '') as date) as signup_date
from {{ source('metroeats_raw', 'customers') }}
