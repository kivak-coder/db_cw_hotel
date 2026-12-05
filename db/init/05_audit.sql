CREATE TABLE bookings_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id INTEGER NOT NULL,
    old_status VARCHAR(20) NOT NULL,
    new_status VARCHAR(20) NOT NULL,
    operation VARCHAR(10) NOT NULL DEFAULT 'UPDATE',
    changed_dt TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE FUNCTION log_booking_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO bookings_audit (
        booking_id,
        old_status,
        new_status
    )
    VALUES (
        OLD.id,
        OLD.status,
        NEW.status
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_bookings_audit
AFTER UPDATE OF status ON bookings
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION log_booking_status_change();


CREATE TABLE rooms_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_id INTEGER NOT NULL,
    old_status VARCHAR(20) NOT NULL,
    new_status VARCHAR(20) NOT NULL,
    operation VARCHAR(10) NOT NULL DEFAULT 'UPDATE',
    changed_dt TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE FUNCTION log_room_status_change()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO rooms_audit (
        room_id,
        old_status,
        new_status
    )
    VALUES (
        OLD.id,
        OLD.status,
        NEW.status
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_rooms_audit
AFTER UPDATE OF status ON rooms
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION log_room_status_change();