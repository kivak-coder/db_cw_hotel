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
