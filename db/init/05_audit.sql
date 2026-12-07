CREATE TABLE bookings_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id INTEGER NOT NULL,
    old_status VARCHAR(20),
    new_status VARCHAR(20),
    operation VARCHAR(10) NOT NULL DEFAULT 'UPDATE',
    changed_dt TIMESTAMPTZ NOT NULL DEFAULT now(),
    changed_data JSONB
);

CREATE TABLE rooms_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_id INTEGER NOT NULL,
    old_status VARCHAR(20),
    new_status VARCHAR(20),
    operation VARCHAR(10) NOT NULL DEFAULT 'UPDATE',
    changed_dt TIMESTAMPTZ NOT NULL DEFAULT now(),
    changed_data JSONB
);
