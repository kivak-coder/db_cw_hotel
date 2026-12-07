BEGIN ISOLATION LEVEL READ COMMITTED;

SET LOCAL lock_timeout = '60s';

WITH new_booking AS (
    INSERT INTO bookings (
        client_id, check_in_date, check_out_date, status
    )
    VALUES (1, DATE '2099-12-10', DATE '2099-12-12', 'pending')
    RETURNING id
)
INSERT INTO booking_rooms (booking_id, room_id, price_at_booking)
SELECT id, 8, 1200.00
FROM new_booking;

-- COMMIT и ROLLBACK выполняются отдельно по инструкции.