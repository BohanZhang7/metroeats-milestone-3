select 'item:' || item_id as item_key, item_id, restaurant_id as catalog_restaurant_id,
       item_name, item_category, base_price,
       case when base_price < 10 then 'under 10'
            when base_price < 20 then '10 to under 20' else '20 and above' end as price_band
from {{ ref('stg_menu_items') }}
