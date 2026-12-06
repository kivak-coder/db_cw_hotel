CREATE OR REPLACE FUNCTION calculate_booking_price(p_booking_id INT)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_total NUMERIC := 0;
    v_rec RECORD;
    v_nights INT;
    v_base_price NUMERIC;
    v_season_price NUMERIC;
    v_season_days INT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM bookings WHERE id = p_booking_id) THEN
        RAISE EXCEPTION 'Бронь с id=% не найдена', p_booking_id;
    END IF;

    FOR v_rec IN
        SELECT br.room_id,
               br.price_at_booking,
               b.check_in_date,
               b.check_out_date,
               r.is_season_price
        FROM booking_rooms br
        JOIN bookings b ON b.id = br.booking_id
        JOIN rooms r ON r.id = br.room_id
        WHERE br.booking_id = p_booking_id
    LOOP
        v_nights := (v_rec.check_out_date - v_rec.check_in_date);
        v_base_price := v_rec.price_at_booking;
        v_total := v_total + v_base_price * v_nights;

        IF v_rec.is_season_price THEN
            SELECT COALESCE(SUM(
                       sp.price * (LEAST(sp.end_date, v_rec.check_out_date)
                                   - GREATEST(sp.start_date, v_rec.check_in_date))
                   ), 0)
            INTO v_season_price
            FROM season_prices sp
            WHERE sp.room_id = v_rec.room_id
              AND sp.start_date < v_rec.check_out_date
              AND sp.end_date   > v_rec.check_in_date;

            SELECT COALESCE(SUM(
                       LEAST(sp.end_date, v_rec.check_out_date)
                       - GREATEST(sp.start_date, v_rec.check_in_date)
                   ), 0)
            INTO v_season_days
            FROM season_prices sp
            WHERE sp.room_id = v_rec.room_id
              AND sp.start_date < v_rec.check_out_date
              AND sp.end_date   > v_rec.check_in_date;

            v_total := v_total - v_base_price * v_season_days + v_season_price;
        END IF;
    END LOOP;

    RETURN v_total;
END;
$$;


CREATE OR REPLACE FUNCTION create_booking(
    p_client_id  INT,
    p_room_id    INT,
    p_check_in   DATE,
    p_check_out  DATE
) RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_booking_id INT;
    v_price NUMERIC;
    v_conflict INT;
BEGIN
    IF p_check_out <= p_check_in THEN
        RAISE EXCEPTION 'Дата выезда (%) должна быть позже даты заезда (%)',
            p_check_out, p_check_in;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM clients WHERE id = p_client_id) THEN
        RAISE EXCEPTION 'Клиент с id=% не найден', p_client_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM rooms WHERE id = p_room_id) THEN
        RAISE EXCEPTION 'Номер с id=% не найден', p_room_id;
    END IF;

    SELECT COUNT(*) INTO v_conflict
    FROM bookings b
    JOIN booking_rooms br ON br.booking_id = b.id
    WHERE br.room_id = p_room_id
      AND b.status IN ('pending','confirmed','checked_in')
      AND b.check_in_date < p_check_out
      AND b.check_out_date > p_check_in;

    IF v_conflict > 0 THEN
        RAISE EXCEPTION 'Номер % уже забронирован на период % — %',
            p_room_id, p_check_in, p_check_out;
    END IF;

    SELECT rt.price INTO v_price
    FROM rooms r
    JOIN room_types rt ON rt.id = r.room_type_id
    WHERE r.id = p_room_id;

    INSERT INTO bookings (client_id, check_in_date, check_out_date, status)
    VALUES (p_client_id, p_check_in, p_check_out, 'pending')
    RETURNING id INTO v_booking_id;

    INSERT INTO booking_rooms (booking_id, room_id, price_at_booking)
    VALUES (v_booking_id, p_room_id, v_price);

    RETURN v_booking_id;
EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Ошибка при создании брони: %', SQLERRM;
END;
$$;

CREATE OR REPLACE FUNCTION cancel_booking(p_booking_id INT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_status TEXT;
BEGIN
    SELECT status INTO v_status FROM bookings WHERE id = p_booking_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Бронь с id=% не найдена', p_booking_id;
    END IF;

    IF v_status = 'checked_out' THEN
        RAISE EXCEPTION 'Нельзя отменить бронь в статусе checked_out';
    END IF;

    IF v_status = 'cancelled' THEN
        RAISE EXCEPTION 'Бронь уже отменена';
    END IF;

    UPDATE bookings SET status = 'cancelled' WHERE id = p_booking_id;
END;
$$;