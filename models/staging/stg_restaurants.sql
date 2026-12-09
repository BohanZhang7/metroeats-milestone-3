select
    cast(nullif(trim(cast(restaurant_id as varchar)), '') as bigint) as restaurant_id,
    nullif(trim(cast(restaurant_name as varchar)), '') as restaurant_name,
    lower(nullif(trim(cast(cuisine as varchar)), '')) as cuisine,
    nullif(trim(cast(city as varchar)), '') as city,
    nullif(trim(cast(state as varchar)), '') as state,
    nullif(trim(cast(zip as varchar)), '') as zip,
    cast(nullif(trim(cast(commission_rate as varchar)), '') as decimal(8,4)) as commission_rate,
    cast(nullif(trim(cast(is_active as varchar)), '') as boolean) as is_active
from {{ source('metroeats_raw', 'restaurants') }}
