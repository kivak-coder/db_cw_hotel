--аналитика и ранжирование по типам номеров: кол-во уникальных бронирований, выручка, средний чек, доля в общей выручке

WITH active_bookings AS (
    SELECT 
        b.id AS booking_id,
        b.status,
        r.room_number,
        rt.id AS room_type_id,
        rt.name AS room_type_name,
        br.price_at_booking
    FROM bookings b
    JOIN booking_rooms br ON b.id = br.booking_id
    JOIN rooms r ON br.room_id = r.id
    JOIN room_types rt ON r.room_type_id = rt.id
    WHERE b.status IN ('confirmed', 'checked_in', 'checked_out')
),
type_aggregations AS (
    SELECT 
        room_type_id,
        room_type_name,
        COUNT(booking_id) AS total_bookings_count,
        SUM(price_at_booking) AS total_revenue,
        ROUND(AVG(price_at_booking), 2) AS avg_booking_price
    FROM active_bookings
    GROUP BY room_type_id, room_type_name
),
ranked_report AS (
    SELECT 
        room_type_name,
        total_bookings_count,
        total_revenue,
        avg_booking_price,
        ROUND(
            (total_revenue * 100.0) / NULLIF(SUM(total_revenue) OVER (), 0), 
            2
        ) AS revenue_share_percent,
        RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
    FROM type_aggregations
)

SELECT 
    revenue_rank AS "Ранг",
    room_type_name AS "Тип номера",
    total_bookings_count AS "Кол-во бронирований",
    total_revenue AS "Общая выручка (руб.)",
    avg_booking_price AS "Средний чек (руб.)",
    revenue_share_percent AS "Доля в общей выручке (%)"
FROM ranked_report
ORDER BY revenue_rank;


