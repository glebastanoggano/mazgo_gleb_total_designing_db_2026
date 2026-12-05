create or replace view mazgo_food.how_much_money as
with recursive delivered_by_month as (
    select date_trunc('month', o.order_timestamp)::date as month_start,
           sum(o.order_amount) as sum_no_commission,
           sum(o.total_amount) as sum_with_commission
    from mazgo_food."order" o
    where o.status = 'доставлен'
    group by date_trunc('month', o.order_timestamp)::date
),
months as (
    select min(d.month_start) as month_start,
           max(d.month_start) as last_month
    from delivered_by_month d
    having count(*) > 0

    union all

    select (m.month_start + interval '1 month')::date,
           m.last_month
    from months m
    where m.month_start < m.last_month
),
pay_by_month as (
    select make_date(cp.year, cp.month, 1) as month_start,
           sum(cp.amount) as courier_pay
    from mazgo_food.courier_pay cp
    group by cp.year, cp.month
),
report as (
    select m.month_start,
           coalesce(d.sum_no_commission, 0)   as sum_no_commission,
           coalesce(d.sum_with_commission, 0) as sum_with_commission,
           coalesce(d.sum_with_commission, 0) - coalesce(d.sum_no_commission, 0) as commission,
           coalesce(p.courier_pay, 0)         as courier_pay
    from months m
    left join delivered_by_month d on d.month_start = m.month_start
    left join pay_by_month p       on p.month_start = m.month_start
)
select to_char(r.month_start, 'YYYY-MM')  as year_month,
       r.sum_no_commission,
       r.sum_with_commission,
       r.commission,
       lag(r.commission) over w              as prev_commission,
       r.commission - lag(r.commission) over w as commission_diff,
       r.courier_pay,
       r.commission - r.courier_pay          as net_profit
from report r
window w as (order by r.month_start)
order by r.month_start;
