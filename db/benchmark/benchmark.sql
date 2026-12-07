BEGIN;

DROP SCHEMA IF EXISTS benchmark CASCADE;

CREATE SCHEMA benchmark;

CREATE TABLE benchmark.clients (
    id SERIAL PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    phone TEXT CHECK (phone ~ '^\+?[0-9]{10,15}$'),
    passport TEXT UNIQUE CHECK (passport ~ '^[0-9]{10}$')
);

CREATE TABLE benchmark.room_types (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    price NUMERIC(10,2) NOT NULL CHECK (price > 0),
    capacity INT NOT NULL CHECK (capacity > 0),
    description TEXT
);

CREATE TABLE benchmark.rooms (
    id SERIAL PRIMARY KEY,
    room_number INT NOT NULL UNIQUE,
    floor INT NOT NULL CHECK (floor > 0),
    area NUMERIC(6,2) NOT NULL CHECK (area > 0),
    room_type_id INT NOT NULL,
    status TEXT NOT NULL DEFAULT 'available'
        CHECK (status IN ('available','occupied','cleaning','maintenance')),
    is_season_price BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_bench_rooms_room_type
        FOREIGN KEY (room_type_id) REFERENCES benchmark.room_types(id) ON DELETE RESTRICT
);

CREATE TABLE benchmark.bookings (
    id SERIAL PRIMARY KEY,
    client_id INT NOT NULL,
    check_in_date DATE NOT NULL,
    check_out_date DATE NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending','confirmed','checked_in','checked_out','cancelled')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (check_out_date > check_in_date),
    CONSTRAINT fk_bench_bookings_client
        FOREIGN KEY (client_id) REFERENCES benchmark.clients(id) ON DELETE RESTRICT
);

CREATE TABLE benchmark.booking_rooms (
    booking_id INT NOT NULL,
    room_id INT NOT NULL,
    price_at_booking NUMERIC(10,2) NOT NULL CHECK (price_at_booking > 0),
    PRIMARY KEY (booking_id, room_id),
    CONSTRAINT fk_bench_booking_rooms_booking
        FOREIGN KEY (booking_id) REFERENCES benchmark.bookings(id) ON DELETE CASCADE,
    CONSTRAINT fk_bench_booking_rooms_room
        FOREIGN KEY (room_id) REFERENCES benchmark.rooms(id) ON DELETE RESTRICT
);

INSERT INTO benchmark.room_types (id, name, price, capacity, description)
SELECT id, name, price, capacity, description FROM public.room_types;

INSERT INTO benchmark.rooms (room_number, floor, area, room_type_id, status, is_season_price)
SELECT room_number, floor, area, room_type_id, status, is_season_price FROM public.rooms;

INSERT INTO benchmark.clients (email, first_name, last_name, phone, passport)
SELECT
    'bench_client_' || i || '@test.ru',
    'Bench',
    'Client' || i,
    '+79' || lpad((100000000 + i)::text, 9, '0'),
    lpad((9000000000 + i)::text, 10, '0')
FROM generate_series(1, 5000) AS i;

INSERT INTO benchmark.bookings (client_id, check_in_date, check_out_date, status, created_at)
SELECT
    (1 + floor(random() * 5000))::int,
    d::date,
    d::date + (3 + floor(random() * 4))::int,
    (ARRAY['pending','confirmed','checked_in','checked_out','cancelled'])[1 + floor(random() * 5)::int],
    now() - (random() * 365)::int * interval '1 day'
FROM (
    SELECT (DATE '2024-01-01' + (random() * 1000)::int * interval '1 day') AS d
    FROM generate_series(1, 100000)
) AS t;

INSERT INTO benchmark.booking_rooms (booking_id, room_id, price_at_booking)
SELECT
    b.id,
    1 + floor(random() * (SELECT count(*) FROM benchmark.rooms))::int,
    3000 + floor(random() * 12000)::numeric
FROM benchmark.bookings b;

COMMIT;

SELECT 'benchmark.clients' AS tbl, count(*) FROM benchmark.clients
UNION ALL SELECT 'benchmark.room_types', count(*) FROM benchmark.room_types
UNION ALL SELECT 'benchmark.rooms', count(*) FROM benchmark.rooms
UNION ALL SELECT 'benchmark.bookings', count(*) FROM benchmark.bookings
UNION ALL SELECT 'benchmark.booking_rooms', count(*) FROM benchmark.booking_rooms;

SELECT 'public.bookings' AS tbl, count(*) FROM public.bookings
UNION ALL SELECT 'public.booking_rooms', count(*) FROM public.booking_rooms;
