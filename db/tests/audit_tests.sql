BEGIN;

UPDATE bookings
SET status = 'confirmed'
WHERE id = (
    SELECT id
    FROM bookings
    WHERE status = 'pending'
    ORDER BY id
    LIMIT 1
);

SELECT * FROM bookings_audit;

UPDATE rooms
SET status = 'maintenance'
WHERE id = (
    SELECT id
    FROM rooms
    WHERE status = 'available'
    ORDER BY id
    LIMIT 1
);

SELECT * FROM rooms_audit;

UPDATE rooms
SET status = status
WHERE id = 1;

SELECT * FROM rooms_audit;

ROLLBACK;

SELECT * FROM bookings_audit;
SELECT * FROM rooms_audit;