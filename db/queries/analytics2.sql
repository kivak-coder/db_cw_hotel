CREATE MATERIALIZED VIEW mv_monthly_occupancy AS
WITH reserved_stays AS (
    SELECT id, check_in_date, check_out_date
    FROM bookings
    WHERE status IN ('confirmed', 'checked_in', 'checked_out')
),
months AS (
    SELECT month_start::date AS month
    FROM (
        SELECT date_trunc('month', min(check_in_date)::timestamp) AS first_month,
               date_trunc('month', (max(check_out_date) - 1)::timestamp) AS last_month
        FROM reserved_stays
    ) bounds
    CROSS JOIN LATERAL generate_series(
        first_month, last_month, interval '1 month'
    ) AS series(month_start)
),
inventory AS (
    SELECT room_type_id, count(*) AS room_count
    FROM rooms
    GROUP BY room_type_id
),
booked_nights AS (
    SELECT date_trunc('month', n.night)::date AS month,
           r.room_type_id,
           count(DISTINCT (r.id, n.night)) AS booked_room_nights
    FROM reserved_stays b
    JOIN booking_rooms br ON br.booking_id = b.id
    JOIN rooms r ON r.id = br.room_id
    CROSS JOIN LATERAL generate_series(
        b.check_in_date::timestamp,
        (b.check_out_date - 1)::timestamp,
        interval '1 day'
    ) AS n(night)
    GROUP BY 1, 2
),
monthly_totals AS (
    SELECT m.month,
           i.room_type_id,
           rt.name AS room_type_name,
           coalesce(b.booked_room_nights, 0) AS booked_room_nights,
           i.room_count * ((m.month + interval '1 month')::date - m.month)
               AS total_room_nights
    FROM months m
    CROSS JOIN inventory i
    JOIN room_types rt ON rt.id = i.room_type_id
    LEFT JOIN booked_nights b
        ON b.month = m.month AND b.room_type_id = i.room_type_id
),
occupancy AS (
    SELECT *,
           round(100.0 * booked_room_nights / total_room_nights, 2)
               AS occupancy_percent
    FROM monthly_totals
)
SELECT *,
       occupancy_percent - lag(occupancy_percent) OVER (
           PARTITION BY room_type_id ORDER BY month
       ) AS change_from_previous_month_pp
FROM occupancy;
