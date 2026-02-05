select 
    orders.id as order_id,
    shipping.id as shipping_id, -- Link back to parent
    
    -- Tax Info
    taxes.title as tax_name,
    tax_money.amount as tax_amount,
    tax_money.currency_code as tax_currency

from {{ ref("stg_base_model") }} as orders

{{ l_unnest(
    root_alias='orders', 
    unnest_list=[('shipping_lines', 'shipping')]
) }}

{{ l_unnest(
    root_alias='shipping', 
    unnest_list=[('tax_lines', 'taxes')]
) }}

{{ l_unnest(
    root_alias='taxes', 
    unnest_list=[('price_set', 'tax_set'), ('presentment_money', 'tax_money')]
) }}

where shipping.id is not null
and tax_money.currency_code = orders.currency