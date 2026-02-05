Select 
    orders.id as order_id,
    line_items.id as line_id,
    line_items.name as line_name,
    line_items.price as line_price,
    line_items.quantity as line_quantity
    from {{ref("stg_base_model")}} as orders
    left join unnest(orders.line_items) as line_items
    where line_items.id is not null
