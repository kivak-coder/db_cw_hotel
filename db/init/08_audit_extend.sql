ALTER TABLE bookings_audit ADD COLUMN IF NOT EXISTS changed_data JSONB;
ALTER TABLE rooms_audit    ADD COLUMN IF NOT EXISTS changed_data JSONB;

CREATE OR REPLACE FUNCTION log_booking_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO bookings_audit (
        booking_id, old_status, new_status, changed_data
    )
    VALUES (
        OLD.id,
        OLD.status,
        NEW.status,
        jsonb_build_object('old', to_jsonb(OLD), 'new', to_jsonb(NEW))
    );
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION log_room_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO rooms_audit (
        room_id, old_status, new_status, changed_data
    )
    VALUES (
        OLD.id,
        OLD.status,
        NEW.status,
        jsonb_build_object('old', to_jsonb(OLD), 'new', to_jsonb(NEW))
    );
    RETURN NEW;
END;
$$;