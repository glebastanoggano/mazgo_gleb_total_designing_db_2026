create or replace function mazgo_food.order_structure_check()
returns trigger
language plpgsql
set search_path = mazgo_food, exts
as $$
begin
    if exists (
        select 1
        from "order" o
        join product p on p.product_id = new.product_id
        where o.order_id = new.order_id
          and p.restaurant_id <> o.restaurant_id
    ) then
        raise exception 'BR-7.3: блюдо % не из ресторана заказа %', new.product_id, new.order_id
            using errcode = 'check_violation';
    end if;

    return new;
end;
$$;

create trigger order_structure_check
before insert or update of order_id, product_id on mazgo_food.order_structure
for each row
execute function mazgo_food.order_structure_check();

create or replace function mazgo_food.restaurant_change_check()
returns trigger
language plpgsql
set search_path = mazgo_food, exts
as $$
begin
    if new.restaurant_id = old.restaurant_id then
        return new;
    end if;

    if tg_table_name = 'order' then
        if exists (
            select 1
            from order_structure os
            join product p on p.product_id = os.product_id
            where os.order_id = new.order_id
              and p.restaurant_id <> new.restaurant_id
        ) then
            raise exception 'BR-7.3: в заказе % есть блюда другого ресторана', new.order_id
                using errcode = 'check_violation';
        end if;
    else
        if exists (
            select 1
            from order_structure os
            join "order" o on o.order_id = os.order_id
            where os.product_id = new.product_id
              and o.restaurant_id <> new.restaurant_id
        ) then
            raise exception 'BR-7.3: блюдо % уже есть в заказах другого ресторана', new.product_id
                using errcode = 'check_violation';
        end if;
    end if;

    return new;
end;
$$;

create trigger order_restaurant_change_check
before update of restaurant_id on mazgo_food."order"
for each row
execute function mazgo_food.restaurant_change_check();

create trigger product_restaurant_change_check
before update of restaurant_id on mazgo_food.product
for each row
execute function mazgo_food.restaurant_change_check();

create or replace function mazgo_food.review_entity_check()
returns trigger
language plpgsql
set search_path = mazgo_food, exts
as $$
begin
    if new.entity_type = 'блюдо' then
        if not exists (select 1 from product p where p.product_id = new.entity_id) then
            raise exception 'BR-9.1: блюдо % не найдено, отзыв оставить нельзя', new.entity_id
                using errcode = 'foreign_key_violation';
        end if;
    elsif new.entity_type = 'ресторан' then
        if not exists (select 1 from restaurant r where r.restaurant_id = new.entity_id) then
            raise exception 'BR-9.1: ресторан % не найден, отзыв оставить нельзя', new.entity_id
                using errcode = 'foreign_key_violation';
        end if;
    end if;

    return new;
end;
$$;

create trigger review_entity_check
before insert or update of entity_type, entity_id on mazgo_food.review
for each row
execute function mazgo_food.review_entity_check();

create or replace function mazgo_food.review_entity_protect()
returns trigger
language plpgsql
set search_path = mazgo_food, exts
as $$
declare
    v_type  review_entity_type;
    v_id    uuid;
begin
    if tg_table_name = 'product' then
        v_type := 'блюдо';
        v_id := old.product_id;
    else
        v_type := 'ресторан';
        v_id := old.restaurant_id;
    end if;

    if exists (
        select 1
        from review r
        where r.entity_type = v_type
          and r.entity_id = v_id
    ) then
        raise exception 'Нельзя удалить % %: на него есть отзывы', v_type, v_id
            using errcode = 'foreign_key_violation';
    end if;

    return old;
end;
$$;

create trigger product_review_protect
before delete on mazgo_food.product
for each row
execute function mazgo_food.review_entity_protect();

create trigger restaurant_review_protect
before delete on mazgo_food.restaurant
for each row
execute function mazgo_food.review_entity_protect();

create or replace function mazgo_food.pay_status_change()
returns trigger
language plpgsql
set search_path = mazgo_food, exts
as $$
declare
    v_orders  uuid[] := '{}';
    v_order   uuid;
begin
    if current_setting('foodexpress.skip_aggregates', true) = 'on' then
        return null;
    end if;

    if tg_op <> 'INSERT' then
        v_orders := v_orders || old.order_id;
    end if;
    if tg_op <> 'DELETE' then
        v_orders := v_orders || new.order_id;
    end if;

    foreach v_order in array v_orders loop
        update "order" o
        set pay_status = (
                select case
                           when count(*) = 0                      then 'ожидает'
                           when bool_or(p.status = 'успех')       then 'оплачен'
                           when bool_or(p.status = 'в_обработке') then 'ожидает'
                           else 'ошибка'
                       end::order_pay_status
                from payment p
                where p.order_id = v_order
            )
        where o.order_id = v_order;
    end loop;

    return null;
end;
$$;

create trigger payment_pay_status_change
after insert or delete or update of order_id, status on mazgo_food.payment
for each row
execute function mazgo_food.pay_status_change();
