select 
    orders.id as order_id,
    
    shipping.title as shipping_title,
    shipping.id as shipping_id,
    
    discount_money.amount as discount_amount,
    discount_money.currency_code as discount_currency_code,
    

from {{ ref("stg_base_model") }} as orders

{{ l_unnest(
    root_alias='orders', 
    unnest_list=[
        ('shipping_lines', 'shipping')
    ]
) }}

{{ l_unnest(
    root_alias='shipping', 
    unnest_list=[
        ('discounted_price_set', 'discount_set'), 
        ('presentment_money', 'discount_money')
    ]
) }}


where shipping.id is not null 
and discount_money.currency_code = orders.currency