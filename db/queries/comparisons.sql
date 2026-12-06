--сравнение средней площади по категории номера и площади номера

WITH room_avg_area AS (
    SELECT 
        r.id AS room_id,
        r.room_number,
        rt.name AS room_type_name,
        r.area,
        AVG(r.area) OVER (PARTITION BY r.room_type_id) AS avg_category_area
    FROM rooms r
    JOIN room_types rt ON r.room_type_id = rt.id
)

SELECT 
    room_id,
    room_number,
    room_type_name,
    area AS room_area,
    ROUND(avg_category_area, 2) AS avg_category_area
FROM room_avg_area
WHERE area > avg_category_area
ORDER BY room_type_name, area DESC;

-- выводит клиентов с активными и одобренными бронями

SELECT 
    c.id AS client_id,
    c.first_name,
    c.last_name,
    c.email,
    c.phone
FROM clients c
WHERE EXISTS (
    SELECT 1 
    FROM bookings b 
    WHERE b.client_id = c.id 
      AND b.status = 'confirmed'
);


-- выводит все свободные номера
SELECT 
    r.id AS room_id,
    r.room_number,
    r.floor,
    r.status AS room_status
FROM rooms r
WHERE NOT EXISTS (
    SELECT 1 
    FROM booking_rooms br
    WHERE br.room_id = r.id
);

-- выводит персонал, у которого зп выше средней по должности (?)
SELECT 
    s1.id AS staff_id,
    s1.first_name,
    s1.last_name,
    s1.position,
    s1.salary
FROM staff s1
WHERE s1.salary > (
    SELECT AVG(s2.salary)
    FROM staff s2
    WHERE s2.position = s1.position
)
ORDER BY s1.position, s1.salary DESC;