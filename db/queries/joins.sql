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