Select 
    orders.id as order_id,
    line_items.id as line_id,
    taxes.title as tax_name,
    tax_money.amount as tax_amount,
    tax_money.currency_code as tax_currency

    from {{ref("stg_base_model")}} as orders
    {{l_unnest(
        'orders',
        [
            ('line_items', 'line_items')
        ]
    )}} 

    {{l_unnest(
        'line_items',
        [
            ('tax_lines', 'taxes')
        ]
    )}} 
    {{l_unnest(
        'taxes',
        [
            ('price_set', 'tax_price_set'),
            ('presentment_money', 'tax_money')
        ]
    )}} 

where taxes.price is not null
and tax_money.currency_code = orders.currency