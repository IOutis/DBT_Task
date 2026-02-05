select 
    order_id, 
    shipping_id,
    count(*) as row_count
from {{ ref('stg_shopify_orders__shipping_lines') }}
group by 1, 2
having count(*) > 1