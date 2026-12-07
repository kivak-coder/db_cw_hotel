CREATE MATERIALIZED VIEW IF NOT EXISTS public.mv_completed_stays AS
SELECT
    b.id AS booking_id,
    c.id AS client_id,
    concat_ws(' ', c.first_name, c.last_name) AS client_name,
    r.room_number,
    b.check_in_date,
    b.check_out_date,
    br.price_at_booking
FROM public.bookings AS b
JOIN public.clients AS c ON c.id = b.client_id
JOIN public.booking_rooms AS br ON br.booking_id = b.id
JOIN public.rooms AS r ON r.id = br.room_id
WHERE b.status = 'checked_out';
