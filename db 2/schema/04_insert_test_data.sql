create or replace procedure mazgo_food.insert_test_data(value int)
language plpgsql
set search_path = mazgo_food, exts
as $$
declare
    v_window_start  date      := (date_trunc('month', current_date) - interval '5 months')::date;
    v_min_date      date      := greatest(v_window_start, current_date - 179);
    v_now           timestamp := localtimestamp;

    v_streets           text[] := array['Ленина', 'Мира', 'Советская', 'Гагарина', 'Пушкина', 'Садовая',
                                        'Лесная', 'Школьная', 'Центральная', 'Молодёжная', 'Набережная',
                                        'Октябрьская', 'Зелёная', 'Победы', 'Строителей', 'Кирова',
                                        'Чехова', 'Лермонтова', 'Солнечная', 'Новая'];
    v_rest_adjectives   text[] := array['Золотой', 'Синий', 'Уютный', 'Старый', 'Весёлый', 'Тихий',
                                        'Северный', 'Южный', 'Пряный', 'Дикий', 'Белый', 'Красный'];
    v_rest_nouns        text[] := array['Дворик', 'Очаг', 'Самовар', 'Котёл', 'Погребок', 'Сад',
                                        'Причал', 'Базар', 'Тандыр', 'Фрегат', 'Маяк', 'Кит'];
    v_rest_descriptions text[] := array['Домашняя кухня и быстрая доставка',
                                        'Европейская кухня в центре города',
                                        'Восточные блюда на углях',
                                        'Паназиатская кухня и роллы',
                                        'Пиццерия с дровяной печью',
                                        'Кофейня и свежая выпечка'];
    v_category_names    text[] := array['Пицца', 'Суши и роллы', 'Бургеры', 'Супы', 'Салаты', 'Десерты',
                                        'Напитки', 'Паста', 'Шашлык', 'Завтраки', 'Выпечка', 'Вок',
                                        'Пельмени', 'Блины', 'Стейки', 'Закуски'];
    v_dish_names        text[] := array['Маргарита', 'Пепперони', 'Цезарь с курицей', 'Греческий салат',
                                        'Борщ', 'Солянка', 'Том ям', 'Филадельфия', 'Калифорния',
                                        'Чизбургер', 'Карбонара', 'Болоньезе', 'Шашлык из свинины',
                                        'Люля-кебаб', 'Сырники', 'Блины с икрой', 'Пельмени домашние',
                                        'Тирамису', 'Чизкейк', 'Морс клюквенный'];
    v_dish_descriptions text[] := array['Готовим из свежих продуктов в день заказа',
                                        'Фирменный рецепт шеф-повара',
                                        'Хит продаж',
                                        'Порция на одного',
                                        'Острое блюдо',
                                        'Подаётся с соусом'];
    v_male_last         text[] := array['Иванов', 'Петров', 'Смирнов', 'Кузнецов', 'Попов', 'Соколов',
                                        'Лебедев', 'Козлов', 'Новиков', 'Морозов', 'Волков', 'Алексеев'];
    v_male_first        text[] := array['Алексей', 'Дмитрий', 'Иван', 'Сергей', 'Андрей', 'Максим',
                                        'Артём', 'Никита', 'Павел', 'Роман'];
    v_male_middle       text[] := array['Алексеевич', 'Дмитриевич', 'Иванович', 'Сергеевич',
                                        'Андреевич', 'Петрович', 'Олегович', 'Игоревич'];
    v_female_last       text[] := array['Иванова', 'Петрова', 'Смирнова', 'Кузнецова', 'Попова',
                                        'Соколова', 'Лебедева', 'Козлова', 'Новикова', 'Морозова'];
    v_female_first      text[] := array['Анна', 'Мария', 'Елена', 'Ольга', 'Наталья', 'Татьяна',
                                        'Дарья', 'Екатерина'];
    v_female_middle     text[] := array['Алексеевна', 'Дмитриевна', 'Ивановна', 'Сергеевна',
                                        'Андреевна', 'Петровна'];
    v_order_notes       text[] := array['Позвонить за 10 минут', 'Оставить у двери',
                                        'Домофон не работает, позвонить', 'Без лука', 'Нужны приборы',
                                        'Не звонить в дверь', 'Сдача с 5000', 'Без комментариев'];
    v_review_texts      text[] := array['Всё отлично, спасибо!', 'Вкусно, но долго везли',
                                        'Курьер вежливый, еда горячая', 'Порции маленькие',
                                        'Закажу ещё', 'Не понравилось', 'Очень вкусно',
                                        'Привезли не то, что заказывал'];

    v_active_statuses   courier_status[] := array_remove(enum_range(null::courier_status), 'уволен');
    v_open_statuses     order_status[]   := array_remove(array_remove(enum_range(null::order_status),
                                                                      'доставлен'), 'отменён');

    v_addresses        uuid[] := '{}';
    v_clients          uuid[] := '{}';
    v_couriers         uuid[] := '{}';
    v_hire_dates       date[] := '{}';
    v_dismissal_dates  date[] := '{}';
    v_categories       uuid[] := '{}';
    v_restaurants      uuid[] := '{}';
    v_products         uuid[] := '{}';
    v_prices           numeric[] := '{}';

    v_orders           uuid[] := '{}';
    v_order_clients    uuid[] := '{}';
    v_order_rests      uuid[] := '{}';
    v_order_statuses   order_status[] := '{}';
    v_order_products   uuid[] := '{}';
    v_order_done_ts    timestamp[] := '{}';

    v_id              uuid;
    v_fio             varchar(150);
    v_rest_base       int;
    v_rest_no         int;
    v_adjective_cnt   int := cardinality(v_rest_adjectives);
    v_noun_cnt        int := cardinality(v_rest_nouns);
    v_rest_name       varchar(100);
    v_hire_date       date;
    v_dismissal_date  date;
    v_courier_status  courier_status;
    v_price           numeric(10,2);

    v_order_id        uuid;
    v_client_idx      int;
    v_rest_idx        int;
    v_courier_idx     int;
    v_period_start    timestamp;
    v_period_end      timestamp;
    v_order_ts        timestamp;
    v_delivery_ts     timestamp;
    v_order_status    order_status;
    v_item_count      int;
    v_slots           int[];
    v_items           uuid[];
    v_item_prices     numeric[];
    v_quantities      numeric[];
    v_quantity        numeric;
    v_max_item        int;
    v_amount          numeric(12,2);
    v_total           numeric(12,2);

    v_entity_type     review_entity_type;
    v_entity_id       uuid;

    v_last_month      date := (v_window_start + interval '5 months')::date;
    v_coefficient     numeric(2,1);
    v_pay             record;

    i int;
    j int;
    k int;
begin
    if value is null or value < 1 then
        raise exception 'insert_test_data: value должен быть положительным, передано %', value;
    end if;

    perform set_config('foodexpress.skip_aggregates', 'on', true);

    for i in 1 .. value loop
        v_id := exts.uuid_generate_v4();
        insert into product_category (product_category_id, product_category_name)
        values (v_id, v_category_names[1 + floor(random() * cardinality(v_category_names))::int]);
        v_categories := v_categories || v_id;
    end loop;

    for i in 1 .. value loop
        v_id := exts.uuid_generate_v4();
        v_hire_date := v_min_date + floor(random() * 14)::int;

        if i > 1 and random() < 0.2 then
            v_courier_status := 'уволен';
            v_dismissal_date := v_hire_date + floor(random() * (current_date - v_hire_date + 1))::int;
        else
            v_courier_status := v_active_statuses[1 + floor(random() * cardinality(v_active_statuses))::int];
            v_dismissal_date := null;
        end if;

        if random() < 0.5 then
            v_fio := v_male_last[1 + floor(random() * cardinality(v_male_last))::int] || ' '
                  || v_male_first[1 + floor(random() * cardinality(v_male_first))::int] || ' '
                  || v_male_middle[1 + floor(random() * cardinality(v_male_middle))::int];
        else
            v_fio := v_female_last[1 + floor(random() * cardinality(v_female_last))::int] || ' '
                  || v_female_first[1 + floor(random() * cardinality(v_female_first))::int] || ' '
                  || v_female_middle[1 + floor(random() * cardinality(v_female_middle))::int];
        end if;

        insert into courier (courier_id, fio, phone_number, status, hire_date, dismissal_date, coefficient)
        values (v_id,
                v_fio,
                '+79' || lpad(floor(random() * 1e9)::bigint::text, 9, '0'),
                v_courier_status,
                v_hire_date,
                v_dismissal_date,
                0.1);

        v_couriers := v_couriers || v_id;
        v_hire_dates := array_append(v_hire_dates, v_hire_date);
        v_dismissal_dates := array_append(v_dismissal_dates, v_dismissal_date);
    end loop;

    for i in 1 .. value * 5 loop
        v_id := exts.uuid_generate_v4();
        insert into address (address_id, street, house_number, apartment_office)
        values (v_id,
                'ул. ' || v_streets[1 + floor(random() * cardinality(v_streets))::int],
                (1 + floor(random() * 150))::int::text
                    || case when random() < 0.15 then 'к' || (1 + floor(random() * 4))::int else '' end,
                case
                    when i <= value or random() < 0.3 then null
                    else case when random() < 0.8 then 'кв. ' else 'оф. ' end
                         || (1 + floor(random() * 300))::int
                end);
        v_addresses := v_addresses || v_id;
    end loop;

    select count(*) into v_rest_base from restaurant;

    for i in 1 .. value loop
        v_id := exts.uuid_generate_v4();
        v_rest_no := v_rest_base + i - 1;
        v_rest_name := v_rest_adjectives[1 + v_rest_no % v_adjective_cnt] || ' '
                    || v_rest_nouns[1 + (v_rest_no / v_adjective_cnt + v_rest_no) % v_noun_cnt]
                    || case
                           when v_rest_no >= v_adjective_cnt * v_noun_cnt
                           then ' №' || (v_rest_no / (v_adjective_cnt * v_noun_cnt) + 1)
                           else ''
                       end;

        insert into restaurant (restaurant_id, restaurant_name, address_id, description,
                                work_start, work_end, company_details, rating, status)
        values (v_id,
                v_rest_name,
                v_addresses[i],
                v_rest_descriptions[1 + floor(random() * cardinality(v_rest_descriptions))::int],
                time '06:00' + floor(random() * 10)::int * interval '30 minutes',
                time '18:00' + floor(random() * 12)::int * interval '30 minutes',
                format('ИНН %s, ОГРН %s, р/с %s',
                       lpad(floor(random() * 1e10)::bigint::text, 10, '0'),
                       lpad(floor(random() * 1e13)::bigint::text, 13, '0'),
                       '40702810' || lpad(floor(random() * 1e12)::bigint::text, 12, '0')),
                null,
                (enum_range(null::restaurant_status))[
                    1 + floor(random() * cardinality(enum_range(null::restaurant_status)))::int]);
        v_restaurants := v_restaurants || v_id;
    end loop;

    for i in 1 .. value loop
        loop
            v_id := exts.uuid_generate_v4();

            insert into client (client_id, login, password, phone_number)
            values (v_id,
                    substr(md5(random()::text), 1, 10) || '@' || substr(md5(random()::text), 1, 8) || '.ru',
                    md5(random()::text),
                    '+79' || lpad(floor(random() * 1e9)::bigint::text, 9, '0'))
            on conflict do nothing;
            exit when found;
        end loop;

        v_clients := v_clients || v_id;
    end loop;

    for k in 0 .. value * 4 - 1 loop
        insert into client_address (client_id, address_id)
        values (v_clients[(k % value) + 1], v_addresses[value + k + 1]);
    end loop;

    if value > 1 then
        for i in 1 .. value loop
            if random() < 0.3 then
                insert into client_address (client_id, address_id)
                values (v_clients[i], v_addresses[value + 1 + floor(random() * value * 4)::int])
                on conflict do nothing;
            end if;
        end loop;
    end if;

    for i in 1 .. value * 5 loop
        v_id := exts.uuid_generate_v4();
        v_price := round((150 + random() * 1350)::numeric, 2);

        insert into product (product_id, product_name, product_category_id, price, restaurant_id,
                             photo_url, rating, status, description)
        values (v_id,
                v_dish_names[1 + floor(random() * cardinality(v_dish_names))::int],
                v_categories[1 + floor(random() * value)::int],
                v_price,
                v_restaurants[((i - 1) % value) + 1],
                case when random() < 0.3 then null
                     else 'https://cdn.foodexpress.ru/img/' || md5(random()::text) || '.jpg'
                end,
                null,
                (enum_range(null::product_status))[
                    1 + floor(random() * cardinality(enum_range(null::product_status)))::int],
                v_dish_descriptions[1 + floor(random() * cardinality(v_dish_descriptions))::int]);

        v_products := v_products || v_id;
        v_prices := v_prices || v_price;
    end loop;

    for i in 1 .. value * 5 loop
        v_order_id := exts.uuid_generate_v4();
        v_client_idx := 1 + floor(random() * value)::int;
        v_rest_idx := 1 + floor(random() * value)::int;
        v_courier_idx := 1 + floor(random() * value)::int;

        v_period_start := v_hire_dates[v_courier_idx]::timestamp;
        v_period_end := least(
            (coalesce(v_dismissal_dates[v_courier_idx], current_date) + 1)::timestamp - interval '1 second',
            v_now);
        v_order_ts := v_period_start + random() * (v_period_end - v_period_start);

        if v_dismissal_dates[v_courier_idx] is null and random() < 0.1 then
            v_order_ts := v_now - random() * interval '3 hours';
            v_order_status := v_open_statuses[1 + floor(random() * cardinality(v_open_statuses))::int];
        else
            v_order_status := case when random() < 0.85 then 'доставлен' else 'отменён' end;
        end if;

        v_delivery_ts := case
                             when v_order_status = 'доставлен'
                             then least(v_order_ts + (20 + random() * 100) * interval '1 minute', v_now)
                         end;

        v_item_count := 1 + floor(random() * 5)::int;
        select array_agg(s order by random()) into v_slots from generate_series(0, 4) as s;

        v_items := '{}';
        v_item_prices := '{}';
        v_quantities := '{}';
        v_amount := 0;
        v_max_item := 1;

        for j in 1 .. v_item_count loop
            k := v_rest_idx + value * v_slots[j];
            v_quantity := case
                              when random() < 0.1 then (1 + floor(random() * 4)::int) * 0.5
                              else 1 + floor(random() * 3)::int
                          end;
            v_items := v_items || v_products[k];
            v_item_prices := v_item_prices || v_prices[k];
            v_quantities := v_quantities || v_quantity;
            v_amount := v_amount + round(v_prices[k] * v_quantity, 2);
            if v_prices[k] > v_item_prices[v_max_item] then
                v_max_item := j;
            end if;
        end loop;

        while v_amount + round(v_amount * 0.10, 2) < 1000 loop
            v_quantities[v_max_item] := v_quantities[v_max_item] + 1;
            v_amount := v_amount + v_item_prices[v_max_item];
        end loop;

        v_total := v_amount + round(v_amount * 0.10, 2);

        insert into "order" (order_id, courier_id, client_id, address_id, restaurant_id,
                             order_timestamp, delivery_timestamp, order_amount,
                             status, pay_status, description)
        values (v_order_id,
                v_couriers[v_courier_idx],
                v_clients[v_client_idx],
                v_addresses[value + v_client_idx + value * floor(random() * 4)::int],
                v_restaurants[v_rest_idx],
                v_order_ts,
                v_delivery_ts,
                v_amount,
                v_order_status,
                'оплачен',
                v_order_notes[1 + floor(random() * cardinality(v_order_notes))::int]);

        for j in 1 .. v_item_count loop
            insert into order_structure (order_id, product_id, quantity)
            values (v_order_id, v_items[j], v_quantities[j]);
        end loop;

        insert into payment (payment_id, order_id, payment_type, amount, transaction_ref,
                             transaction_timestamp, status)
        values (exts.uuid_generate_v4(),
                v_order_id,
                (enum_range(null::payment_type))[
                    1 + floor(random() * cardinality(enum_range(null::payment_type)))::int],
                v_total,
                'TX' || upper(replace(exts.uuid_generate_v4()::text, '-', '')),
                least(v_order_ts + random() * interval '10 minutes', v_now),
                'успех');

        v_orders := v_orders || v_order_id;
        v_order_clients := v_order_clients || v_clients[v_client_idx];
        v_order_rests := v_order_rests || v_restaurants[v_rest_idx];
        v_order_statuses := v_order_statuses || v_order_status;
        v_order_products := v_order_products || v_items[1];
        v_order_done_ts := v_order_done_ts || coalesce(v_delivery_ts, v_order_ts);
    end loop;

    for i in 1 .. cardinality(v_orders) loop
        if v_order_statuses[i] = 'доставлен' then
            v_entity_type := (enum_range(null::review_entity_type))[
                1 + floor(random() * cardinality(enum_range(null::review_entity_type)))::int];
        else
            v_entity_type := 'заказ';
        end if;

        v_entity_id := case v_entity_type
                           when 'блюдо'    then v_order_products[i]
                           when 'ресторан' then v_order_rests[i]
                           else v_orders[i]
                       end;

        insert into review (review_id, client_id, review_timestamp, entity_id, entity_type,
                            order_id, description, photo_url, rating)
        values (exts.uuid_generate_v4(),
                v_order_clients[i],
                least(v_order_done_ts[i] + random() * interval '3 days', v_now),
                v_entity_id,
                v_entity_type,
                v_orders[i],
                v_review_texts[1 + floor(random() * cardinality(v_review_texts))::int],
                case when random() < 0.2
                     then 'https://cdn.foodexpress.ru/reviews/' || md5(random()::text) || '.jpg'
                end,
                1 + floor(random() * 5)::int);
    end loop;

    update product p
    set rating = s.avg_rating
    from (
        select r.entity_id, round(avg(r.rating), 2) as avg_rating
        from review r
        where r.entity_type = 'блюдо'
          and r.entity_id = any (v_products)
        group by r.entity_id
    ) s
    where p.product_id = s.entity_id;

    update restaurant rs
    set rating = s.avg_rating
    from (
        select r.entity_id, round(avg(r.rating), 2) as avg_rating
        from review r
        where r.entity_type = 'ресторан'
          and r.entity_id = any (v_restaurants)
        group by r.entity_id
    ) s
    where rs.restaurant_id = s.entity_id;

    for v_pay in
        select c.idx::int                    as idx,
               ms.month_start::date          as month_start,
               coalesce(d.delivered_cnt, 0)  as delivered_cnt,
               coalesce(d.commission_sum, 0) as commission_sum
        from unnest(v_couriers) with ordinality as c (courier_id, idx)
        cross join generate_series(v_window_start::timestamp,
                                   v_last_month::timestamp,
                                   interval '1 month') as ms (month_start)
        left join (
            select o.courier_id,
                   date_trunc('month', o.order_timestamp) as month_start,
                   count(*)          as delivered_cnt,
                   sum(o.commission) as commission_sum
            from "order" o
            where o.status = 'доставлен'
              and o.courier_id = any (v_couriers)
            group by o.courier_id, date_trunc('month', o.order_timestamp)
        ) d on d.courier_id = c.courier_id
           and d.month_start = ms.month_start
        order by c.idx, ms.month_start
    loop
        if v_pay.month_start = v_window_start then
            v_coefficient := 0.1;
        end if;

        insert into courier_pay (year, month, courier_id, amount, coefficient_used)
        values (extract(year from v_pay.month_start)::int,
                extract(month from v_pay.month_start)::int,
                v_couriers[v_pay.idx],
                round(v_coefficient * v_pay.commission_sum, 2),
                v_coefficient);

        if v_dismissal_dates[v_pay.idx] is null
           or v_pay.month_start < date_trunc('month', v_dismissal_dates[v_pay.idx]) then
            v_coefficient := case
                                 when v_pay.delivered_cnt <= 150 then 0.1
                                 when v_pay.delivered_cnt <= 250 then 0.2
                                 when v_pay.delivered_cnt <= 500 then 0.3
                                 else 0.5
                             end;
        end if;

        if v_pay.month_start = v_last_month then
            update courier
            set coefficient = v_coefficient
            where courier_id = v_couriers[v_pay.idx];
        end if;
    end loop;

    perform set_config('foodexpress.skip_aggregates', 'off', true);
end;
$$;
