create or replace procedure mazgo_food.erase_test_data()
language plpgsql
set search_path = mazgo_food, exts
as $$
begin
    perform set_config('foodexpress.skip_aggregates', 'on', true);

    delete from review;
    delete from payment;
    delete from order_structure;
    delete from "order";
    delete from courier_pay;
    delete from client_address;
    delete from product;
    delete from restaurant;
    delete from product_category;
    delete from courier;
    delete from client;
    delete from address;

    perform set_config('foodexpress.skip_aggregates', 'off', true);
end;
$$;
