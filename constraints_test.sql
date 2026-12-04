INSERT INTO clients (email, first_name, last_name, phone, passport)
VALUES ('bad_phone@test.ru', 'Bad', 'Phone', 'not-a-phone', '9999999991');

INSERT INTO clients (email, first_name, last_name, phone, passport)
VALUES ('bad_passport@test.ru', 'Bad', 'Passport', '+79990000998', 'abc123');

INSERT INTO room_types (name, price, capacity, description)
VALUES ('Negative price', -100.00, 2, 'Should fail');

INSERT INTO room_types (name, price, capacity, description)
VALUES ('Zero capacity', 1000.00, 0, 'Should fail');

INSERT INTO rooms (room_number, floor, area, room_type_id, status)
VALUES (9991, -1, 20.00, 1, 'available');

INSERT INTO rooms (room_number, floor, area, room_type_id, status)
VALUES (9992, 1, 0.00, 1, 'available');

INSERT INTO rooms (room_number, floor, area, room_type_id, status)
VALUES (9993, 1, 20.00, 1, 'abrakadabra');

INSERT INTO staff (email, first_name, last_name, phone, passport, position, salary)
VALUES ('bad_salary@test.ru', 'Bad', 'Salary', '+79990000997', '9999999992', 'tester', -1000.00);

INSERT INTO shifts (staff_id, shift_date, start_time, end_time)
VALUES (1, '2026-12-01', '18:00', '09:00');

INSERT INTO bookings (client_id, check_in_date, check_out_date, status)
VALUES (1, '2026-12-10', '2026-12-15', 'abob');

INSERT INTO bookings (client_id, check_in_date, check_out_date, status)
VALUES (1, '2026-12-20', '2026-12-15', 'pending');