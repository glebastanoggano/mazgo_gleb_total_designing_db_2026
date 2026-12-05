create or replace procedure mazgo_food.courier_salary()
language plpgsql
set search_path = mazgo_food, exts
as $$
declare
    v_month_start  date := date_trunc('month', current_date)::date;
    v_year         int  := extract(year from current_date)::int;
    v_month        int  := extract(month from current_date)::int;
begin
    with stats as (
        select c.courier_id,
               c.status,
               c.coefficient,
               count(o.order_id)              as delivered_cnt,
               coalesce(sum(o.commission), 0) as commission_sum
        from courier c
        left join "order" o
               on o.courier_id = c.courier_id
              and o.status = 'доставлен'
              and o.order_timestamp >= v_month_start
              and o.order_timestamp <  v_month_start + interval '1 month'
        group by c.courier_id, c.status, c.coefficient
    ),
    salary as (
        insert into courier_pay (year, month, courier_id, amount, coefficient_used)
        select v_year,
               v_month,
               s.courier_id,
               round(s.coefficient * s.commission_sum, 2),
               s.coefficient
        from stats s
        on conflict (year, month, courier_id) do update
        set amount = excluded.amount,
            coefficient_used = excluded.coefficient_used
    )
    update courier c
    set coefficient = case
                          when s.delivered_cnt <= 150 then 0.1
                          when s.delivered_cnt <= 250 then 0.2
                          when s.delivered_cnt <= 500 then 0.3
                          else 0.5
                      end
    from stats s
    where c.courier_id = s.courier_id
      and s.status <> 'уволен';
end;
$$;
