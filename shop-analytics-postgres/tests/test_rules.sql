-- Run after seeding. Each block raises an exception if a rule is broken.
set search_path = shop, public;
\set ON_ERROR_STOP on

begin;

do $$
declare
    v_order bigint;
    v_stock_before int;
    v_stock_after int;
    v_total numeric;
begin
    select stock into v_stock_before from products where product_id = 1;

    v_order := place_order(1, '[{"product_id": 1, "quantity": 2}]');

    select stock into v_stock_after from products where product_id = 1;
    select total_amount into v_total from orders where order_id = v_order;

    assert v_stock_after = v_stock_before - 2, 'stock should drop by the ordered quantity';
    assert v_total = 2 * (select unit_price from products where product_id = 1),
           'order total should equal quantity * price';

    call cancel_order(v_order);
    select stock into v_stock_after from products where product_id = 1;
    assert v_stock_after = v_stock_before, 'cancelling should restock';
end $$;

do $$
begin
    begin
        perform place_order(1, '[{"product_id": 1, "quantity": 99999999}]');
        raise exception 'over-ordering should have been rejected';
    exception when check_violation then
        null;  -- expected: stock cannot go negative
    end;
end $$;

do $$
begin
    begin
        insert into customers (email, full_name) values ('not-an-email', 'Bad Row');
        raise exception 'invalid email should have been rejected';
    exception when check_violation then
        null;
    end;
end $$;

do $$
begin
    assert (select count(*) from orders o
            where o.total_amount <>
                  coalesce((select sum(quantity * unit_price) from order_items where order_id = o.order_id), 0)) = 0,
           'every order total must match its items';
end $$;

rollback;
\echo All tests passed.
