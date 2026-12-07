--выводит статистику по номерам (кол-во, площадь, мин/макс этаж)

SELECT 
    rt.name AS room_type_name,
    COUNT(r.id) AS total_rooms,
    ROUND(AVG(r.area), 2) AS average_area,
    MIN(r.floor) AS min_floor,
    MAX(r.floor) AS max_floor
FROM room_types rt   
LEFT JOIN rooms r ON rt.id = r.room_type_id
GROUP BY rt.id, rt.name;

--выводит статистику по клиентам (кол-во бронирований, сумма потраченных на бронирования, среняя цена номера)
SELECT 
    c.id AS client_id,
    c.first_name || ' ' || c.last_name AS client_full_name,
    c.email,
    COUNT(DISTINCT b.id) AS total_bookings,
    SUM(br.price_at_booking) AS total_spent,
    ROUND(AVG(br.price_at_booking), 2) AS avg_room_price_per_booking
FROM clients c
JOIN bookings b ON c.id = b.client_id
JOIN booking_rooms br ON b.id = br.booking_id
GROUP BY c.id, c.first_name, c.last_name, c.email
HAVING COUNT(DISTINCT b.id) > 1 
   AND SUM(br.price_at_booking) > 15000.00
ORDER BY total_spent DESC;

--выводит статистику сезонных цен по типам номеров (средняя, мин/макс, общее кол-во) 
SELECT 
    rt.name AS room_type_name,
    rt.price AS base_catalog_price,
    COUNT(DISTINCT r.id) AS seasonal_rooms_count,
    ROUND(AVG(sp.price), 2) AS avg_season_price,
    MIN(sp.price) AS min_season_price,
    MAX(sp.price) AS max_season_price
FROM room_types rt
JOIN rooms r ON rt.id = r.room_type_id
JOIN season_prices sp ON r.id = sp.room_id
WHERE r.is_season_price = TRUE
GROUP BY rt.id, rt.name, rt.price
HAVING AVG(sp.price) > rt.price;