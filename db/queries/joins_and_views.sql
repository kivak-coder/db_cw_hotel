--выводит все бронирования клиентов

SELECT 
    b.id AS booking_id,
    c.first_name || ' ' || c.last_name AS client_name,
    c.email AS client_email,
    r.room_number,
    b.check_in_date,
    b.check_out_date,
    b.status AS booking_status,
    br.price_at_booking
FROM bookings b
JOIN clients c ON b.client_id = c.id
JOIN booking_rooms br ON b.id = br.booking_id
JOIN rooms r ON br.room_id = r.id;

--выводит все свободные номера
SELECT 
    r.id AS room_id,
    r.room_number,
    rt.name AS room_type_name,
    rt.price AS standard_price,
    r.status AS room_status
FROM rooms r
JOIN room_types rt ON r.room_type_id = rt.id
LEFT JOIN booking_rooms br ON r.id = br.room_id
WHERE br.booking_id IS NULL;

--выводит все бронирования номеров (с номерами вместе) после июня 2026 года
SELECT DISTINCT
    c.id AS client_id,
    c.first_name,
    c.last_name,
    c.phone,
    b.check_in_date,
    rt.name AS room_type,
    rt.price
FROM clients c
JOIN bookings b ON c.id = b.client_id
JOIN booking_rooms br ON b.id = br.booking_id
JOIN rooms r ON br.room_id = r.id
JOIN room_types rt ON r.room_type_id = rt.id
WHERE b.status = 'confirmed'
  AND rt.price > 5000.00
  AND b.check_in_date >= '2026-06-01'
ORDER BY b.check_in_date;

-- выводит все бронирования
CREATE VIEW v_booking_register AS
SELECT b.id AS booking_id,
       c.id AS client_id,
       concat_ws(' ', c.first_name, c.last_name) AS client_name,
       r.room_number,
       b.check_in_date,
       b.check_out_date,
       b.status,
       br.price_at_booking
FROM bookings b
JOIN clients c ON c.id = b.client_id
JOIN booking_rooms br ON br.booking_id = b.id
JOIN rooms r ON r.id = br.room_id;

--выводит все незавершенные уборки
CREATE VIEW v_cleaning_queue AS
SELECT cl.id AS cleaning_id,
       r.room_number,
       cl.scheduled_at,
       cl.status,
       s.id AS staff_id,
       CASE WHEN s.id IS NOT NULL
            THEN concat_ws(' ', s.first_name, s.last_name)
       END AS staff_name
FROM cleanings cl
JOIN rooms r ON r.id = cl.room_id
LEFT JOIN staff s ON s.id = cl.staff_id
WHERE cl.status IN ('scheduled', 'in_progress');