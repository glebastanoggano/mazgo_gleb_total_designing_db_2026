create table mazgo_food.client (
    client_id     uuid        not null default exts.uuid_generate_v4(),
    login         varchar(50) not null,
    password      varchar(32) not null,
    phone_number  varchar(12) not null,
    constraint client_pk primary key (client_id),
    constraint client_login_uq unique (login),
    constraint client_phone_uq unique (phone_number),
    constraint client_login_chk check (btrim(login) <> ''),
    constraint client_password_chk check (password ~ '^[0-9a-f]{32}$'),
    constraint client_phone_chk check (phone_number ~ '^\+7[0-9]{10}$')
);

create table mazgo_food.address (
    address_id        uuid         not null default exts.uuid_generate_v4(),
    street            varchar(100) not null,
    house_number      varchar(10)  not null,
    apartment_office  varchar(10),
    constraint address_pk primary key (address_id),
    constraint address_street_chk check (btrim(street) <> ''),
    constraint address_house_chk check (btrim(house_number) <> ''),
    constraint address_apartment_chk check (apartment_office is null or btrim(apartment_office) <> '')
);

create table mazgo_food.client_address (
    client_id   uuid not null,
    address_id  uuid not null,
    constraint client_address_pk primary key (client_id, address_id),
    constraint client_address_client_fk foreign key (client_id)
        references mazgo_food.client (client_id) on delete cascade,
    constraint client_address_address_fk foreign key (address_id)
        references mazgo_food.address (address_id) on delete restrict
);

create table mazgo_food.restaurant (
    restaurant_id    uuid         not null default exts.uuid_generate_v4(),
    restaurant_name  varchar(100) not null,
    address_id       uuid         not null,
    description      text         not null,
    work_start       time         not null,
    work_end         time         not null,
    company_details  text         not null,
    rating           numeric(3,2),
    status           mazgo_food.restaurant_status not null default 'активен',
    constraint restaurant_pk primary key (restaurant_id),
    constraint restaurant_address_uq unique (address_id),
    constraint restaurant_address_fk foreign key (address_id)
        references mazgo_food.address (address_id) on delete restrict,
    constraint restaurant_name_chk check (btrim(restaurant_name) <> ''),
    constraint restaurant_details_chk check (btrim(company_details) <> ''),
    constraint restaurant_work_time_chk check (work_end > work_start),
    constraint restaurant_rating_chk check (rating between 0 and 5)
);

create table mazgo_food.courier (
    courier_id      uuid         not null default exts.uuid_generate_v4(),
    fio             varchar(150) not null,
    phone_number    varchar(12)  not null,
    status          mazgo_food.courier_status not null default 'свободен',
    hire_date       date         not null default current_date,
    dismissal_date  date,
    coefficient     numeric(2,1) not null default 0.1,
    constraint courier_pk primary key (courier_id),
    constraint courier_fio_chk check (btrim(fio) <> ''),
    constraint courier_phone_chk check (phone_number ~ '^\+7[0-9]{10}$'),
    constraint courier_coefficient_chk check (coefficient between 0.1 and 0.5),
    constraint courier_dismissed_chk check (status <> 'уволен' or dismissal_date is not null),
    constraint courier_dismissal_date_chk check (dismissal_date >= hire_date)
);

create table mazgo_food.courier_pay (
    year              int           not null,
    month             int           not null,
    courier_id        uuid          not null,
    amount            numeric(12,2) not null,
    coefficient_used  numeric(2,1)  not null,
    constraint courier_pay_pk primary key (year, month, courier_id),
    constraint courier_pay_courier_fk foreign key (courier_id)
        references mazgo_food.courier (courier_id) on delete restrict,
    constraint courier_pay_month_chk check (month between 1 and 12),
    constraint courier_pay_amount_chk check (amount >= 0),
    constraint courier_pay_coefficient_chk check (coefficient_used between 0.1 and 0.5)
);

create table mazgo_food.product_category (
    product_category_id    uuid        not null default exts.uuid_generate_v4(),
    product_category_name  varchar(50) not null,
    constraint product_category_pk primary key (product_category_id),
    constraint product_category_name_chk check (btrim(product_category_name) <> '')
);

create table mazgo_food.product (
    product_id           uuid          not null default exts.uuid_generate_v4(),
    product_name         varchar(100)  not null,
    product_category_id  uuid          not null,
    price                numeric(10,2) not null,
    restaurant_id        uuid          not null,
    photo_url            text,
    rating               numeric(3,2),
    status               mazgo_food.product_status not null default 'доступно',
    description          text          not null,
    constraint product_pk primary key (product_id),
    constraint product_category_fk foreign key (product_category_id)
        references mazgo_food.product_category (product_category_id) on delete restrict,
    constraint product_restaurant_fk foreign key (restaurant_id)
        references mazgo_food.restaurant (restaurant_id) on delete restrict,
    constraint product_name_chk check (btrim(product_name) <> ''),
    constraint product_price_chk check (price >= 0),
    constraint product_rating_chk check (rating between 0 and 5),
    constraint product_photo_url_chk check (photo_url ~* '^https?://\S+$')
);

create table mazgo_food."order" (
    order_id            uuid          not null default exts.uuid_generate_v4(),
    courier_id          uuid          not null,
    client_id           uuid          not null,
    address_id          uuid          not null,
    restaurant_id       uuid          not null,
    order_timestamp     timestamp     not null default localtimestamp,
    delivery_timestamp  timestamp,
    order_amount        numeric(12,2) not null,
    commission          numeric(12,2) generated always as (round(order_amount * 0.10, 2)) stored,
    total_amount        numeric(12,2) generated always as (order_amount + round(order_amount * 0.10, 2)) stored,
    status              mazgo_food.order_status     not null default 'создан',
    pay_status          mazgo_food.order_pay_status not null default 'ожидает',
    description         text          not null,
    constraint order_pk primary key (order_id),
    constraint order_courier_fk foreign key (courier_id)
        references mazgo_food.courier (courier_id) on delete restrict,
    constraint order_client_fk foreign key (client_id)
        references mazgo_food.client (client_id) on delete restrict,
    constraint order_address_fk foreign key (address_id)
        references mazgo_food.address (address_id) on delete restrict,
    constraint order_restaurant_fk foreign key (restaurant_id)
        references mazgo_food.restaurant (restaurant_id) on delete restrict,
    constraint order_client_address_fk foreign key (client_id, address_id)
        references mazgo_food.client_address (client_id, address_id) on delete restrict,
    constraint order_total_uq unique (order_id, total_amount),
    constraint order_total_min_chk check (total_amount >= 1000),
    constraint order_delivery_time_chk check (delivery_timestamp >= order_timestamp),
    constraint order_delivered_chk check (status <> 'доставлен' or delivery_timestamp is not null)
);

create table mazgo_food.payment (
    payment_id             uuid          not null default exts.uuid_generate_v4(),
    order_id               uuid          not null,
    payment_type           mazgo_food.payment_type   not null,
    amount                 numeric(12,2) not null,
    transaction_ref        varchar(64)   not null,
    transaction_timestamp  timestamp     not null default localtimestamp,
    status                 mazgo_food.payment_status not null default 'в_обработке',
    constraint payment_pk primary key (payment_id),
    constraint payment_order_fk foreign key (order_id)
        references mazgo_food."order" (order_id) on delete restrict,
    constraint payment_order_amount_fk foreign key (order_id, amount)
        references mazgo_food."order" (order_id, total_amount) on update cascade on delete restrict,
    constraint payment_transaction_uq unique (transaction_ref),
    constraint payment_transaction_chk check (btrim(transaction_ref) <> '')
);

create unique index payment_one_success_uq
    on mazgo_food.payment (order_id)
    where status = 'успех';

create table mazgo_food.order_structure (
    order_id    uuid         not null,
    product_id  uuid         not null,
    quantity    numeric(8,3) not null,
    constraint order_structure_pk primary key (order_id, product_id),
    constraint order_structure_order_fk foreign key (order_id)
        references mazgo_food."order" (order_id) on delete cascade,
    constraint order_structure_product_fk foreign key (product_id)
        references mazgo_food.product (product_id) on delete restrict,
    constraint order_structure_quantity_chk check (quantity > 0)
);

create table mazgo_food.review (
    review_id         uuid      not null default exts.uuid_generate_v4(),
    client_id         uuid      not null,
    review_timestamp  timestamp not null default localtimestamp,
    entity_id         uuid      not null,
    entity_type       mazgo_food.review_entity_type not null,
    order_id          uuid      not null,
    description       text      not null,
    photo_url         text,
    rating            smallint  not null,
    constraint review_pk primary key (review_id),
    constraint review_client_fk foreign key (client_id)
        references mazgo_food.client (client_id) on delete restrict,
    constraint review_order_fk foreign key (order_id)
        references mazgo_food."order" (order_id) on delete restrict,
    constraint review_entity_uq unique (order_id, entity_type, entity_id),
    constraint review_rating_chk check (rating between 1 and 5),
    constraint review_order_entity_chk check (entity_type <> 'заказ' or entity_id = order_id),
    constraint review_photo_url_chk check (photo_url ~* '^https?://\S+$')
);

create index client_address_address_idx on mazgo_food.client_address (address_id);
create index product_restaurant_idx on mazgo_food.product (restaurant_id);
create index product_category_idx on mazgo_food.product (product_category_id);
create index order_client_address_idx on mazgo_food."order" (client_id, address_id);
create index order_restaurant_idx on mazgo_food."order" (restaurant_id);
create index order_courier_time_idx on mazgo_food."order" (courier_id, order_timestamp);
create index order_status_time_idx on mazgo_food."order" (status, order_timestamp);
create index order_structure_product_idx on mazgo_food.order_structure (product_id);
create index payment_order_idx on mazgo_food.payment (order_id);
create index review_entity_idx on mazgo_food.review (entity_type, entity_id);
create index review_client_idx on mazgo_food.review (client_id);
