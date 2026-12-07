CREATE OR REPLACE FUNCTION check_booking_overlap()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_check_in  DATE;
    v_check_out DATE;
    v_conflict  INT;
BEGIN
    SELECT check_in_date, check_out_date
    INTO v_check_in, v_check_out
    FROM bookings
    WHERE id = NEW.booking_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Бронь с id=% не найдена', NEW.booking_id;
    END IF;

    SELECT COUNT(*) INTO v_conflict
    FROM bookings b
    JOIN booking_rooms br ON br.booking_id = b.id
    WHERE br.room_id = NEW.room_id
      AND b.id <> NEW.booking_id
      AND b.status IN ('pending','confirmed','checked_in')
      AND b.check_in_date  < v_check_out
      AND b.check_out_date > v_check_in;

    IF v_conflict > 0 THEN
        RAISE EXCEPTION 'Номер % уже забронирован на период % — %',
            NEW.room_id, v_check_in, v_check_out;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_booking_rooms_overlap
BEFORE INSERT OR UPDATE ON booking_rooms
FOR EACH ROW
EXECUTE FUNCTION check_booking_overlap();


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
    ELSIF NEW.status = 'cancelled' AND OLD.status <> 'cancelled' THEN
        UPDATE rooms SET status = 'available'
        WHERE id IN (SELECT room_id FROM booking_rooms WHERE booking_id = NEW.id)
          AND status = 'occupied';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_bookings_room_status
AFTER UPDATE OF status ON bookings
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION update_room_status_on_booking();