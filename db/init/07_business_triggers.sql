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
