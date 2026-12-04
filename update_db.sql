BEGIN;

WITH new_client AS (
    INSERT INTO clients (email, first_name, last_name, phone, passport)
    VALUES ('anna.smirnova@example.com', 'Анна', 'Смирнова', '+79998887766', '4512789632')
    RETURNING id
),
new_booking AS (
    INSERT INTO bookings (client_id, check_in_date, check_out_date, status)
    SELECT id, '2026-07-10', '2026-07-15', 'pending'
    FROM new_client
    RETURNING id
)
INSERT INTO booking_rooms (booking_id, room_id, price_at_booking)
SELECT nb.id, 1, 4500.00
FROM new_booking nb;

COMMIT;


UPDATE bookings
SET status = 'confirmed'
WHERE status = 'pending' 
  AND client_id = (SELECT id FROM clients WHERE email = 'anna.smirnova@example.com');



UPDATE staff
SET salary = salary * 1.12
WHERE position = 'Administrator';


DELETE FROM staff
WHERE id = 99; 


BEGIN;

UPDATE rooms
SET status = 'maintenance'
WHERE floor = 2;

SELECT id, room_number, status FROM rooms WHERE floor = 2;

ROLLBACK;
