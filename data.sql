
INSERT INTO clients (email, first_name, last_name, phone, passport) VALUES
('ivan@mail.ru',     'Ivan',     'Ivanov',     '+79990000001', '1234567890'),
('petr@mail.ru',     'Petr',     'Petrov',     '+79990000002', '1234567891'),
('anna@mail.ru',     'Anna',     'Sidorova',   '+79990000003', '1234567892'),
('maria@mail.ru',    'Maria',    'Kuznetsova', '+79990000004', '1234567893'),
('sergey@mail.ru',   'Sergey',   'Smirnov',    '+79990000005', '1234567894'),
('elena@mail.ru',    'Elena',    'Popova',     '+79990000006', '1234567895'),
('dmitry@mail.ru',   'Dmitry',   'Volkov',     '+79990000007', '1234567896'),
('olga@mail.ru',     'Olga',     'Morozova',   '+79990000008', '1234567897'),
('alexey@mail.ru',   'Alexey',   'Novikov',    '+79990000009', '1234567898'),
('tatiana@mail.ru',  'Tatiana',  'Fedorova',   '+79990000010', '1234567899'),
('nikolay@mail.ru',  'Nikolay',  'Sokolov',    '+79990000011', '1234567800'),
('irina@mail.ru',    'Irina',    'Mikhailova', '+79990000012', '1234567801'),
('andrey@mail.ru',   'Andrey',   'Belov',      '+79990000013', '1234567802'),
('svetlana@mail.ru', 'Svetlana', 'Orlova',     '+79990000014', '1234567803'),
('maxim@mail.ru',    'Maxim',    'Kiselev',    '+79990000015', '1234567804');

INSERT INTO room_types (name, price, capacity, description) VALUES
('Standard',     3500.00,  2, 'Double room with one bed or two single beds'),
('Lux',          8000.00,  3, 'Spacious room with a living area and city view'),
('Presidential', 20000.00, 4, 'Two-level room with panoramic view and jacuzzi');

INSERT INTO rooms (room_number, floor, area, room_type_id, status) VALUES
(101, 1, 18.50, 1, 'available'),
(102, 1, 18.50, 1, 'available'),
(103, 1, 20.00, 1, 'cleaning'),
(104, 2, 20.00, 1, 'available'),
(105, 2, 35.00, 2, 'occupied'),
(106, 2, 35.00, 2, 'available'),
(201, 3, 20.00, 1, 'available'),
(202, 3, 38.00, 2, 'available'),
(203, 3, 38.00, 2, 'maintenance'),
(204, 4, 40.00, 2, 'available'),
(205, 4, 65.00, 3, 'available'),
(206, 4, 65.00, 3, 'available'),
(301, 5, 40.00, 2, 'available'),
(302, 5, 40.00, 2, 'cleaning'),
(303, 5, 70.00, 3, 'available'),
(304, 6, 70.00, 3, 'available'),
(305, 6, 75.00, 3, 'available'),
(401, 7, 22.00, 1, 'available'),
(402, 7, 42.00, 2, 'available'),
(403, 8, 80.00, 3, 'available');

INSERT INTO staff (email, first_name, last_name, phone, passport, position, salary) VALUES
('admin1@hotel.ru',    'Olga',      'Smirnova',  '+79161110001', '2345678901', 'administrator', 60000.00),
('cleaner1@hotel.ru',  'Natalia',   'Ivanova',   '+79161110002', '2345678902', 'cleaner',       40000.00),
('cleaner2@hotel.ru',  'Ekaterina', 'Petrova',   '+79161110003', '2345678903', 'cleaner',       40000.00),
('manager1@hotel.ru',  'Vladimir',  'Sidorov',   '+79161110004', '2345678904', 'manager',       75000.00),
('cleaner3@hotel.ru',  'Liudmila',  'Sokolova',  '+79161110005', '2345678905', 'cleaner',       40000.00),
('admin2@hotel.ru',    'Igor',      'Kuznetsov', '+79161110006', '2345678906', 'administrator', 60000.00),
('security1@hotel.ru', 'Viktor',    'Popov',     '+79161110007', '2345678907', 'security',      45000.00),
('cleaner4@hotel.ru',  'Galina',    'Lebedeva',  '+79161110008', '2345678908', 'cleaner',       40000.00),
('manager2@hotel.ru',  'Roman',     'Kozlov',    '+79161110009', '2345678909', 'manager',       75000.00),
('cleaner5@hotel.ru',  'Valentina', 'Novikova',  '+79161110010', '2345678910', 'cleaner',       40000.00);

INSERT INTO shifts (staff_id, start_time, end_time) VALUES
(1,  '2026-10-01 08:00:00+03', '2026-10-01 16:00:00+03'),
(2,  '2026-10-01 09:00:00+03', '2026-10-01 17:00:00+03'),
(3,  '2026-10-01 09:00:00+03', '2026-10-01 17:00:00+03'),
(4,  '2026-10-01 10:00:00+03', '2026-10-01 18:00:00+03'),
(5,  '2026-10-02 09:00:00+03', '2026-10-02 17:00:00+03'),
(1,  '2026-10-02 08:00:00+03', '2026-10-02 16:00:00+03'),
(6,  '2026-10-02 08:00:00+03', '2026-10-02 16:00:00+03'),
(7,  '2026-10-02 20:00:00+03', '2026-10-02 23:59:00+03'),
(8,  '2026-10-03 09:00:00+03', '2026-10-03 17:00:00+03'),
(9,  '2026-10-03 10:00:00+03', '2026-10-03 18:00:00+03'),
(10, '2026-10-03 09:00:00+03', '2026-10-03 17:00:00+03'),
(2,  '2026-10-04 09:00:00+03', '2026-10-04 17:00:00+03'),
(3,  '2026-10-04 09:00:00+03', '2026-10-04 17:00:00+03'),
(4,  '2026-10-04 10:00:00+03', '2026-10-04 18:00:00+03'),
(5,  '2026-10-05 09:00:00+03', '2026-10-05 17:00:00+03'),
(6,  '2026-10-05 08:00:00+03', '2026-10-05 16:00:00+03'),
(7,  '2026-10-05 20:00:00+03', '2026-10-05 23:59:00+03'),
(8,  '2026-10-06 09:00:00+03', '2026-10-06 17:00:00+03'),
(9,  '2026-10-06 10:00:00+03', '2026-10-06 18:00:00+03'),
(10, '2026-10-06 09:00:00+03', '2026-10-06 17:00:00+03'),
(1,  '2026-10-07 08:00:00+03', '2026-10-07 16:00:00+03'),
(2,  '2026-10-07 09:00:00+03', '2026-10-07 17:00:00+03'),
(3,  '2026-10-07 09:00:00+03', '2026-10-07 17:00:00+03'),
(4,  '2026-10-08 10:00:00+03', '2026-10-08 18:00:00+03'),
(5,  '2026-10-08 09:00:00+03', '2026-10-08 17:00:00+03');

INSERT INTO bookings (client_id, check_in_date, check_out_date, status) VALUES
(1, '2026-10-15', '2026-10-18', 'confirmed'),
(2, '2026-10-16', '2026-10-20', 'confirmed'),
(3, '2026-10-17', '2026-10-19', 'pending'),
(4, '2026-10-20', '2026-10-25', 'confirmed'),
(5, '2026-10-22', '2026-10-24', 'cancelled'),
(6, '2026-11-01', '2026-11-05', 'pending'),
(7, '2026-11-10', '2026-11-15', 'confirmed');

INSERT INTO booking_rooms (booking_id, room_id, price_at_booking) VALUES
(1, 1,  3500.00),
(2, 5,  8000.00),
(3, 7,  3500.00),
(4, 11, 20000.00),
(5, 3,  3500.00),
(6, 8,  8000.00),
(7, 13, 8000.00);

INSERT INTO cleanings (room_id, staff_id, scheduled_at, status) VALUES
(1,  2,    '2026-10-19 12:00:00+03', 'scheduled'),
(5,  3,    '2026-10-21 11:00:00+03', 'scheduled'),
(7,  5,    '2026-10-20 11:00:00+03', 'in_progress'),
(11, 8,    '2026-10-26 10:00:00+03', 'scheduled'),
(3,  2,    '2026-10-25 12:00:00+03', 'done'),
(8,  10,   '2026-11-06 11:00:00+03', 'scheduled'),
(13, 3,    '2026-11-16 11:00:00+03', 'scheduled'),
(2,  5,    '2026-10-01 14:00:00+03', 'done'),
(9,  1, '2026-10-02 15:00:00+03', 'cancelled'),
(15, 8,    '2026-10-03 10:00:00+03', 'done');