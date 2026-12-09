select
    cast(nullif(trim(cast(source_row as varchar)), '') as bigint) as source_row,
    cast(nullif(trim(cast(order_id as varchar)), '') as bigint) as order_id,
    cast(nullif(trim(cast(order_datetime as varchar)), '') as timestamp) as order_datetime,
    cast(nullif(trim(cast(customer_id as varchar)), '') as bigint) as customer_id,
    cast(nullif(trim(cast(restaurant_id as varchar)), '') as bigint) as restaurant_id,
    cast(nullif(trim(cast(item_id as varchar)), '') as bigint) as item_id,
    cast(nullif(trim(cast(unit_price as varchar)), '') as decimal(18,2)) as unit_price,
    cast(nullif(trim(cast(quantity as varchar)), '') as integer) as quantity,
    cast(nullif(trim(cast(line_total as varchar)), '') as decimal(18,2)) as line_total,
    cast(nullif(trim(cast(discount as varchar)), '') as decimal(18,2)) as discount,
    lower(nullif(trim(cast(payment_method as varchar)), '')) as payment_method,
    lower(nullif(trim(cast(order_status as varchar)), '')) as order_status
from {{ source('metroeats_raw', 'orders') }}
