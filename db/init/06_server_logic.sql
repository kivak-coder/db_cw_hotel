-- ???????? ??????????? ??? ???????????? ?????? ? ??????????? ?????????.
CREATE OR REPLACE FUNCTION assert_no_booking_overlap()
RETURNS VOID
LANGUAGE plpgsql
VOLATILE AS $$
BEGIN
    PERFORM pg_advisory_xact_lock(190017, 1);
    IF EXISTS (
        SELECT 1
        FROM booking_rooms br1
        JOIN bookings b1 ON b1.id = br1.booking_id
        JOIN booking_rooms br2
            ON br1.room_id = br2.room_id
            AND br1.booking_id < br2.booking_id
        JOIN bookings b2 ON b2.id = br2.booking_id
        WHERE b1.status <> 'cancelled'
          AND b2.status <> 'cancelled'
          AND b1.check_in_date < b2.check_out_date
          AND b2.check_in_date < b1.check_out_date
    ) THEN
        RAISE EXCEPTION USING
            ERRCODE ='P1002',
            MESSAGE = 'Overlapping room bookings';
    END IF;

END;
$$;

CREATE OR REPLACE FUNCTION check_booking_overlap()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM assert_no_booking_overlap();
    RETURN NULL;
END;
$$;

SELECT assert_no_booking_overlap();

CREATE OR REPLACE TRIGGER trg_booking_rooms_overlap
AFTER INSERT OR UPDATE ON booking_rooms
FOR EACH STATEMENT
EXECUTE FUNCTION check_booking_overlap();

CREATE OR REPLACE TRIGGER trg_bookings_overlap
AFTER UPDATE ON bookings
FOR EACH STATEMENT
EXECUTE FUNCTION check_booking_overlap();


CREATE OR REPLACE FUNCTION check_booking_status()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF (OLD.status = 'pending'
        AND NEW.status IN ('confirmed', 'cancelled'))
    OR (OLD.status = 'confirmed'
        AND NEW.status IN ('checked_in', 'cancelled'))
    OR (OLD.status = 'checked_in'
        AND NEW.status = 'checked_out')
    THEN
        RETURN NEW;
    END IF;

    RAISE EXCEPTION USING
        ERRCODE = 'P1001',
        MESSAGE = format(
            'Invalid status transition: %s -> %s', OLD.status, NEW.status
        );
END;
$$;

CREATE OR REPLACE TRIGGER trg_booking_status
BEFORE UPDATE OF status ON bookings
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION check_booking_status();


-- SQL-???????? ? ??????????????.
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
            SELECT COALESCE(SUM(price * nights), 0), COALESCE(SUM(nights), 0)
            INTO v_season_price, v_season_days
            FROM (
                SELECT sp.price,
                       LEAST(sp.end_date, v_rec.check_out_date)
                           - GREATEST(sp.start_date, v_rec.check_in_date) AS nights
                FROM season_prices sp
                WHERE sp.room_id = v_rec.room_id
                  AND sp.start_date < v_rec.check_out_date
                  AND sp.end_date > v_rec.check_in_date
            ) AS seasonal_stays;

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
BEGIN
    SELECT rt.price INTO v_price
    FROM rooms r
    JOIN room_types rt ON rt.id = r.room_type_id
    WHERE r.id = p_room_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION USING
            ERRCODE = '23503',
            MESSAGE = format('Номер с id=%s не найден', p_room_id);
    END IF;

    INSERT INTO bookings (client_id, check_in_date, check_out_date, status)
    VALUES (p_client_id, p_check_in, p_check_out, 'pending')
    RETURNING id INTO v_booking_id;

    INSERT INTO booking_rooms (booking_id, room_id, price_at_booking)
    VALUES (v_booking_id, p_room_id, v_price);

    RETURN v_booking_id;
END;
$$;

CREATE OR REPLACE FUNCTION cancel_booking(p_booking_id INT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_status TEXT;
BEGIN
    SELECT status INTO v_status
    FROM bookings
    WHERE id = p_booking_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Бронь с id=% не найдена', p_booking_id;
    END IF;

    IF v_status = 'cancelled' THEN
        RAISE EXCEPTION USING ERRCODE = 'P1001', MESSAGE = 'Бронь уже отменена';
    END IF;

    UPDATE bookings SET status = 'cancelled' WHERE id = p_booking_id;
END;
$$;


-- ????????????? ?????? ??? ????????? ? ??????.
CREATE OR REPLACE FUNCTION update_room_status_on_booking()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.status = 'checked_in' AND OLD.status <> 'checked_in' THEN
        UPDATE rooms SET status = 'occupied'
        WHERE id IN (SELECT room_id FROM booking_rooms WHERE booking_id = NEW.id);
    ELSIF NEW.status = 'checked_out' AND OLD.status <> 'checked_out' THEN
        UPDATE rooms SET status = 'cleaning'
        WHERE id IN (SELECT room_id FROM booking_rooms WHERE booking_id = NEW.id);
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_bookings_room_status
AFTER UPDATE OF status ON bookings
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION update_room_status_on_booking();


-- ????? ? ?????????? ????????? ????? ????????? ????????.
ALTER TABLE bookings_audit ADD COLUMN IF NOT EXISTS changed_data JSONB;
ALTER TABLE rooms_audit    ADD COLUMN IF NOT EXISTS changed_data JSONB;

ALTER TABLE bookings_audit
    ALTER COLUMN old_status DROP NOT NULL,
    ALTER COLUMN new_status DROP NOT NULL;
ALTER TABLE rooms_audit
    ALTER COLUMN old_status DROP NOT NULL,
    ALTER COLUMN new_status DROP NOT NULL;

CREATE OR REPLACE FUNCTION log_booking_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    old_data JSONB := to_jsonb(OLD);
    new_data JSONB := to_jsonb(NEW);
BEGIN
    IF old_data IS NOT DISTINCT FROM new_data THEN
        RETURN NULL;
    END IF;

    INSERT INTO bookings_audit (
        booking_id, old_status, new_status, operation, changed_data
    )
    VALUES (
        COALESCE((new_data->>'id')::INT, (old_data->>'id')::INT),
        old_data->>'status',
        new_data->>'status',
        TG_OP,
        jsonb_build_object('old', old_data, 'new', new_data)
    );
    RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION log_room_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    old_data JSONB := to_jsonb(OLD);
    new_data JSONB := to_jsonb(NEW);
BEGIN
    IF old_data IS NOT DISTINCT FROM new_data THEN
        RETURN NULL;
    END IF;

    INSERT INTO rooms_audit (
        room_id, old_status, new_status, operation, changed_data
    )
    VALUES (
        COALESCE((new_data->>'id')::INT, (old_data->>'id')::INT),
        old_data->>'status',
        new_data->>'status',
        TG_OP,
        jsonb_build_object('old', old_data, 'new', new_data)
    );
    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER trg_bookings_audit
AFTER INSERT OR UPDATE OR DELETE ON bookings
FOR EACH ROW
EXECUTE FUNCTION log_booking_status_change();

CREATE OR REPLACE TRIGGER trg_rooms_audit
AFTER INSERT OR UPDATE OR DELETE ON rooms
FOR EACH ROW
EXECUTE FUNCTION log_room_status_change();
