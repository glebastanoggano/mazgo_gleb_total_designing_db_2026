create or replace function mazgo_food.get_statistic()
returns table (
    restaurant_name    varchar,
    best_product_name  varchar,
    total_amount       numeric,
    avg_amount         numeric,
    best_user          varchar
)
language sql
stable
as $$
    with delivered as materialized (
        select o.order_id,
               o.restaurant_id,
               o.client_id,
               o.total_amount
        from mazgo_food."order" o
        where o.status = 'доставлен'
    ),
    amounts as (
        select d.restaurant_id,
               sum(d.total_amount)           as total_amount,
               round(avg(d.total_amount), 2) as avg_amount
        from delivered d
        group by d.restaurant_id
    ),
    best_product as (
        select distinct on (d.restaurant_id)
               d.restaurant_id,
               p.product_name
        from delivered d
        join mazgo_food.order_structure os on os.order_id = d.order_id
        join mazgo_food.product p on p.product_id = os.product_id
        group by d.restaurant_id, p.product_id, p.product_name
        order by d.restaurant_id, sum(os.quantity) desc, random()
    ),
    best_client as (
        select distinct on (d.restaurant_id)
               d.restaurant_id,
               c.login
        from delivered d
        join mazgo_food.client c on c.client_id = d.client_id
        group by d.restaurant_id, c.client_id, c.login
        order by d.restaurant_id, count(*) desc, random()
    )
    select r.restaurant_name,
           bp.product_name,
           coalesce(a.total_amount, 0),
           coalesce(a.avg_amount, 0),
           bc.login
    from mazgo_food.restaurant r
    left join amounts a       on a.restaurant_id = r.restaurant_id
    left join best_product bp on bp.restaurant_id = r.restaurant_id
    left join best_client bc  on bc.restaurant_id = r.restaurant_id
    order by r.restaurant_name;
$$;
