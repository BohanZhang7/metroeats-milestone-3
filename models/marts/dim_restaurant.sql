select 'restaurant:' || restaurant_id as restaurant_key,
       restaurant_id, restaurant_name, cuisine, city, state, zip, commission_rate, is_active
from {{ ref('stg_restaurants') }}
