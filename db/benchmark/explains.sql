EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    to_char(m.month, 'YYYY-MM') AS month,
    count(DISTINCT b.id) AS bookings_count
FROM generate_series('2025-01-01'::date, '2025-12-01'::date, '1 month') AS m(month)
JOIN benchmark.bookings b
    ON b.check_in_date < (m.month + interval '1 month')
   AND b.check_out_date > m.month
WHERE b.status IN ('pending','confirmed','checked_in','checked_out')
GROUP BY m.month
ORDER BY m.month;
;
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    rt.name AS room_type,
    count(*) AS bookings_count,
    sum(br.price_at_booking) AS revenue
FROM benchmark.booking_rooms br
JOIN benchmark.bookings b ON b.id = br.booking_id
JOIN benchmark.rooms r ON r.id = br.room_id
JOIN benchmark.room_types rt ON rt.id = r.room_type_id
WHERE b.check_in_date >= '2025-01-01'
  AND b.check_in_date < '2026-01-01'
  AND b.status IN ('confirmed','checked_in','checked_out')
GROUP BY rt.name
ORDER BY revenue DESC;
;
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    c.id,
    c.last_name || ' ' || c.first_name AS client,
    count(b.id) AS bookings_count
FROM benchmark.clients c
JOIN benchmark.bookings b ON b.client_id = c.id
WHERE b.status IN ('confirmed','checked_in','checked_out')
GROUP BY c.id, c.last_name, c.first_name
ORDER BY bookings_count DESC
LIMIT 10;
;