-- Monthly revenue with month-over-month growth and a running total.
set search_path = shop, public;

select month,
       orders,
       revenue,
       round(100.0 * (revenue - lag(revenue) over w) / nullif(lag(revenue) over w, 0), 1) as mom_pct,
       sum(revenue) over (order by month) as cumulative_revenue
from mv_monthly_revenue
window w as (order by month)
order by month;
