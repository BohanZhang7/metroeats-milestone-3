select
    cast(nullif(trim(cast(item_id as varchar)), '') as bigint) as item_id,
    cast(nullif(trim(cast(restaurant_id as varchar)), '') as bigint) as restaurant_id,
    nullif(trim(cast(item_name as varchar)), '') as item_name,
    lower(nullif(trim(cast(item_category as varchar)), '')) as item_category,
    cast(nullif(trim(cast(base_price as varchar)), '') as decimal(18,2)) as base_price
from {{ source('metroeats_raw', 'menu_items') }}
