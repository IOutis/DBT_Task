{{config(materialized = 'ephemeral')}}
with cte as (
    Select * from {{source("shopify_orders",'shopify_orders')}}
),
deduplicated as (
    select * from cte qualify row_number() over (partition by id order by updated_at desc) = 1
)
select * from deduplicated