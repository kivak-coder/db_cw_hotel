BEGIN;

CREATE SCHEMA IF NOT EXISTS benchmark;

CREATE TABLE IF NOT EXISTS benchmark.clients       (LIKE public.clients       INCLUDING ALL);
CREATE TABLE IF NOT EXISTS benchmark.room_types    (LIKE public.room_types    INCLUDING ALL);
CREATE TABLE IF NOT EXISTS benchmark.rooms         (LIKE public.rooms         INCLUDING ALL);
CREATE TABLE IF NOT EXISTS benchmark.bookings      (LIKE public.bookings      INCLUDING ALL);
CREATE TABLE IF NOT EXISTS benchmark.booking_rooms (LIKE public.booking_rooms INCLUDING ALL);

TRUNCATE benchmark.booking_rooms, benchmark.bookings RESTART IDENTITY;
TRUNCATE benchmark.clients, benchmark.rooms, benchmark.room_types RESTART IDENTITY CASCADE;

INSERT INTO benchmark.room_types
SELECT * FROM public.room_types;

INSERT INTO benchmark.rooms
SELECT * FROM public.rooms;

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
    1 + floor(random() * 50)::int,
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