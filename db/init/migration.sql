create table season_prices (
    id serial primary key,
    room_id int,
    price numeric(6, 2) not null check (price > 0),
    start_date time not null,
    end_date time not null,
    constraint  fk_room_id foreign key (room_id) references rooms(id) on delete restrict,
);

alter table rooms 
    add column is_season_price boolean default false;