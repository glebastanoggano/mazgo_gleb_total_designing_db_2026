create or replace procedure mazgo_food.add_product(
    p_restaurant_id        uuid,
    p_product_category_id  uuid,
    p_name                 varchar,
    p_price                numeric,
    p_rating               numeric default null,
    p_status               mazgo_food.product_status default 'доступно',
    p_description          text default null,
    p_photo_url            text default null
)
language plpgsql
set search_path = mazgo_food, exts
as $$
declare
    v_product_id uuid := exts.uuid_generate_v4();
begin
    if p_restaurant_id is null
       or not exists (select 1 from restaurant r where r.restaurant_id = p_restaurant_id) then
        raise exception 'add_product: ресторан с id % не найден', p_restaurant_id
            using errcode = 'foreign_key_violation';
    end if;

    if p_product_category_id is null
       or not exists (select 1 from product_category pc where pc.product_category_id = p_product_category_id) then
        raise exception 'add_product: категория блюд с id % не найдена', p_product_category_id
            using errcode = 'foreign_key_violation';
    end if;

    if p_name is null or btrim(p_name) = '' then
        raise exception 'add_product: название блюда не может быть пустым (BR-5.2)'
            using errcode = 'check_violation';
    end if;

    if char_length(p_name) > 100 then
        raise exception 'add_product: название блюда длиннее 100 символов'
            using errcode = 'string_data_right_truncation';
    end if;

    if p_price is null or p_price < 0 then
        raise exception 'add_product: цена блюда должна быть неотрицательной (BR-5.3), передано %', p_price
            using errcode = 'check_violation';
    end if;

    if p_rating is not null and (p_rating < 0 or p_rating > 5) then
        raise exception 'add_product: рейтинг блюда должен быть от 0 до 5 (BR-5.4), передано %', p_rating
            using errcode = 'check_violation';
    end if;

    if p_status is null then
        raise exception 'add_product: статус блюда обязателен (BR-5.5)'
            using errcode = 'not_null_violation';
    end if;

    if p_description is null then
        raise exception 'add_product: описание блюда обязательно (BR-5.2)'
            using errcode = 'not_null_violation';
    end if;

    if p_photo_url is not null and p_photo_url !~* '^https?://\S+$' then
        raise exception 'add_product: фотография должна быть ссылкой http(s):// (BR-5.6), передано %', p_photo_url
            using errcode = 'check_violation';
    end if;

    insert into product (product_id, product_name, product_category_id, price, restaurant_id,
                         photo_url, rating, status, description)
    values (v_product_id, p_name, p_product_category_id, p_price, p_restaurant_id,
            p_photo_url, p_rating, p_status, p_description);

    raise notice 'add_product: добавлено блюдо %', v_product_id;
end;
$$;
