create or replace function mazgo_food.rating_change()
returns trigger
language plpgsql
set search_path = mazgo_food, exts
as $$
declare
    v_types  review_entity_type[] := '{}';
    v_ids    uuid[] := '{}';
    i        int;
begin
    if current_setting('foodexpress.skip_aggregates', true) = 'on' then
        return null;
    end if;

    if tg_op <> 'INSERT' then
        v_types := v_types || old.entity_type;
        v_ids := v_ids || old.entity_id;
    end if;
    if tg_op <> 'DELETE' then
        v_types := v_types || new.entity_type;
        v_ids := v_ids || new.entity_id;
    end if;

    for i in 1 .. cardinality(v_ids) loop
        if v_types[i] = 'блюдо' then
            update product p
            set rating = (
                    select round(avg(r.rating), 2)
                    from review r
                    where r.entity_type = 'блюдо'
                      and r.entity_id = v_ids[i]
                )
            where p.product_id = v_ids[i];
        elsif v_types[i] = 'ресторан' then
            update restaurant rs
            set rating = (
                    select round(avg(r.rating), 2)
                    from review r
                    where r.entity_type = 'ресторан'
                      and r.entity_id = v_ids[i]
                )
            where rs.restaurant_id = v_ids[i];
        end if;
    end loop;

    return null;
end;
$$;

create trigger review_rating_change
after insert or delete or update of entity_type, entity_id, rating on mazgo_food.review
for each row
execute function mazgo_food.rating_change();
