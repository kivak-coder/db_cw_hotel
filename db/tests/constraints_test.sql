BEGIN;

CREATE FUNCTION pg_temp.expect_error(
    test_name TEXT,
    query TEXT,
    expected_state TEXT
)
RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE query;
    EXCEPTION WHEN OTHERS THEN
        IF SQLSTATE = expected_state THEN
            RAISE NOTICE 'PASS: %', test_name;
            RETURN;
        ELSE
            RAISE EXCEPTION 'FAIL: %. %',
                test_name, SQLERRM;
        END IF;
    END;

    RAISE EXCEPTION 'FAIL: %. Expected error', test_name;
END;
$$;


--Проверка CHECK

SELECT pg_temp.expect_error(
    'Invalid phone',
    $$INSERT INTO clients
      (email, first_name, last_name, phone, passport)
      VALUES ('bad_phone@test.ru', 'Bad', 'Phone',
              'not-a-phone', '9999999991')$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Invalid passport',
    $$INSERT INTO clients
      (email, first_name, last_name, phone, passport)
      VALUES ('bad_passport@test.ru', 'Bad', 'Passport',
              '+79990000998', 'abc123')$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Negative price',
    $$INSERT INTO room_types (name, price, capacity)
      VALUES ('Negative price', -100, 2)$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Zero capacity',
    $$INSERT INTO room_types (name, price, capacity)
      VALUES ('Zero capacity', 1000, 0)$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Invalid floor',
    $$INSERT INTO rooms
      (room_number, floor, area, room_type_id)
      VALUES (9991, -1, 20, 1)$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Zero area',
    $$INSERT INTO rooms
      (room_number, floor, area, room_type_id)
      VALUES (9992, 1, 0, 1)$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Invalid room status',
    $$INSERT INTO rooms
      (room_number, floor, area, room_type_id, status)
      VALUES (9993, 1, 20, 1, 'abrakadabra')$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Negative salary',
    $$INSERT INTO staff
      (email, first_name, last_name, phone,
       passport, position, salary)
      VALUES ('bad_salary@test.ru', 'Bad', 'Salary',
              '+79990000997', '9999999992',
              'tester', -1000)$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Invalid shift period',
    $$INSERT INTO shifts
      (staff_id, start_time, end_time)
      VALUES (1, '2099-12-01 18:00+03',
                 '2099-12-01 09:00+03')$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Invalid booking status',
    $$INSERT INTO bookings
      (client_id, check_in_date, check_out_date, status)
      VALUES (1, '2099-12-10', '2099-12-15', 'abob')$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Invalid booking dates',
    $$INSERT INTO bookings
      (client_id, check_in_date, check_out_date, status)
      VALUES (1, '2099-12-20', '2099-12-15', 'pending')$$,
    '23514'
);


-- Проверка UNIQUE, NOT NULL и FOREIGN KEY

SELECT pg_temp.expect_error(
    'Duplicate room number',
    $$INSERT INTO rooms
      (room_number, floor, area, room_type_id)
      VALUES (101, 1, 20, 1)$$,
    '23505'
);

SELECT pg_temp.expect_error(
    'Missing client email',
    $$INSERT INTO clients
      (email, first_name, last_name)
      VALUES (NULL, 'Test', 'Client')$$,
    '23502'
);

SELECT pg_temp.expect_error(
    'Nonexistent client',
    $$INSERT INTO bookings
      (client_id, check_in_date, check_out_date)
      VALUES (-1, '2099-12-10', '2099-12-15')$$,
    '23503'
);


--Проверка сезонных цен

SELECT pg_temp.expect_error(
    'Negative seasonal price',
    $$INSERT INTO season_prices
      (room_id, price, start_date, end_date)
      VALUES (1, -500, '2099-06-01', '2099-09-01')$$,
    '23514'
);

SELECT pg_temp.expect_error(
    'Invalid seasonal period',
    $$INSERT INTO season_prices
      (room_id, price, start_date, end_date)
      VALUES (1, 5000, '2099-09-01', '2099-06-01')$$,
    '23514'
);


--Проверка пересечения смен

INSERT INTO shifts (staff_id, start_time, end_time)
VALUES (1, '2099-01-01 08:00+03',
           '2099-01-01 16:00+03');

SELECT pg_temp.expect_error(
    'Overlapping shifts',
    $$INSERT INTO shifts
      (staff_id, start_time, end_time)
      VALUES (1, '2099-01-01 12:00+03',
                 '2099-01-01 20:00+03')$$,
    '23P01'
);

--Соседние смены разрешены

INSERT INTO shifts (staff_id, start_time, end_time)
VALUES (1, '2099-01-01 16:00+03',
           '2099-01-02 00:00+03');


-- Проверка пересечений бронирований и переходов статусов

DO $$
DECLARE
    booking1 INT;
    booking2 INT;
    booking3 INT;
BEGIN
    INSERT INTO bookings
        (client_id, check_in_date, check_out_date, status)
    VALUES (1, '2099-01-10', '2099-01-15', 'pending')
    RETURNING id INTO booking1;

    INSERT INTO booking_rooms
        (booking_id, room_id, price_at_booking)
    VALUES (booking1, 1, 3500);

    INSERT INTO bookings
        (client_id, check_in_date, check_out_date, status)
    VALUES (2, '2099-01-12', '2099-01-17', 'pending')
    RETURNING id INTO booking2;

    PERFORM pg_temp.expect_error(
        'Overlapping bookings',
        format(
            'INSERT INTO booking_rooms
             (booking_id, room_id, price_at_booking)
             VALUES (%s, 1, 3500)', booking2
        ),
        'P1002'
    );

    --Заезд в день выезда разрешён

    INSERT INTO bookings
        (client_id, check_in_date, check_out_date, status)
    VALUES (2, '2099-01-15', '2099-01-20', 'pending')
    RETURNING id INTO booking3;

    INSERT INTO booking_rooms
        (booking_id, room_id, price_at_booking)
    VALUES (booking3, 1, 3500);

    RAISE NOTICE 'PASS: Adjacent bookings';

    -- Нельзя сразу завершить ожидающее бронирование

    PERFORM pg_temp.expect_error(
        'Invalid status transition',
        format(
            'UPDATE bookings SET status = %L WHERE id = %s',
            'checked_out', booking1
        ),
        'P1001'
    );

    -- Разрешённые переходы

    UPDATE bookings SET status = 'confirmed'
    WHERE id = booking1;

    UPDATE bookings SET status = 'checked_in'
    WHERE id = booking1;

    UPDATE bookings SET status = 'checked_out'
    WHERE id = booking1;

    RAISE NOTICE 'PASS: Valid status transitions';

    -- Завершённое бронирование нельзя открыть повторно

    PERFORM pg_temp.expect_error(
        'Reopening completed booking',
        format(
            'UPDATE bookings SET status = %L WHERE id = %s',
            'confirmed', booking1
        ),
        'P1001'
    );

    -- Отменённое бронирование не блокирует номер

    UPDATE bookings SET status = 'cancelled'
    WHERE id = booking2;

    INSERT INTO booking_rooms
        (booking_id, room_id, price_at_booking)
    VALUES (booking2, 1, 3500);

    RAISE NOTICE 'PASS: Cancelled booking';
END;
$$;


DO $$
BEGIN
    RAISE NOTICE 'ALL CONSTRAINT TESTS PASSED';
END;
$$;

ROLLBACK;
