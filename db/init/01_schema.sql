CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TABLE clients (
    id SERIAL PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    phone TEXT CHECK (phone ~ '^\+?[0-9]{10,15}$'),
    passport TEXT UNIQUE CHECK (passport ~ '^[0-9]{10}$')
);

CREATE TABLE room_types (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    price NUMERIC(10,2) NOT NULL CHECK (price > 0),
    capacity INT NOT NULL CHECK (capacity > 0),
    description TEXT
);

CREATE TABLE rooms (
    id SERIAL PRIMARY KEY,
    room_number INT NOT NULL UNIQUE,
    floor INT NOT NULL CHECK (floor > 0),
    area NUMERIC(6,2) NOT NULL CHECK (area > 0),
    room_type_id INT NOT NULL,
    status TEXT NOT NULL DEFAULT 'available'
        CHECK (status IN ('available','occupied','cleaning','maintenance')),
    CONSTRAINT fk_rooms_room_type
        FOREIGN KEY (room_type_id) REFERENCES room_types(id) ON DELETE RESTRICT
);

CREATE TABLE staff (
    id SERIAL PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    phone TEXT CHECK (phone ~ '^\+?[0-9]{10,15}$'),
    passport TEXT UNIQUE CHECK (passport ~ '^[0-9]{10}$'),
    position TEXT NOT NULL,
    salary NUMERIC(10,2) NOT NULL CHECK (salary > 0)
);

CREATE TABLE shifts (
    id SERIAL PRIMARY KEY,
    staff_id INT NOT NULL,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    CONSTRAINT fk_shifts_staff
        FOREIGN KEY (staff_id)
        REFERENCES staff(id) ON DELETE CASCADE,
    CHECK (end_time > start_time),
    UNIQUE (staff_id, start_time),
    CONSTRAINT no_overlapping_shifts
        EXCLUDE USING gist (
            staff_id WITH =,
            tstzrange(start_time, end_time, '[)') WITH &&
        )
);

CREATE TABLE bookings (
    id SERIAL PRIMARY KEY,
    client_id INT NOT NULL,
    check_in_date DATE NOT NULL,
    check_out_date DATE NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending','confirmed','checked_in','checked_out','cancelled')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (check_out_date > check_in_date),
    CONSTRAINT fk_bookings_client
        FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE RESTRICT
);

CREATE TABLE booking_rooms (
    booking_id INT NOT NULL,
    room_id INT NOT NULL,
    price_at_booking NUMERIC(10,2) NOT NULL CHECK (price_at_booking > 0),
    PRIMARY KEY (booking_id, room_id),
    CONSTRAINT fk_booking_rooms_booking
        FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE,
    CONSTRAINT fk_booking_rooms_room
        FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE RESTRICT
);

CREATE TABLE cleanings (
    id SERIAL PRIMARY KEY,
    room_id INT NOT NULL,
    staff_id INT,
    scheduled_at TIMESTAMPTZ NOT NULL,
    status TEXT NOT NULL DEFAULT 'scheduled'
        CHECK (status IN ('scheduled','in_progress','done','cancelled')),
    CONSTRAINT fk_cleanings_room
        FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE,
    CONSTRAINT fk_cleanings_staff
        FOREIGN KEY (staff_id) REFERENCES staff(id) ON DELETE SET NULL
);


CREATE OR REPLACE FUNCTION check_booking_overlap()
RETURNS TRIGGER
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

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_booking_rooms_overlap
AFTER INSERT OR UPDATE ON booking_rooms
FOR EACH STATEMENT
EXECUTE FUNCTION check_booking_overlap();

CREATE TRIGGER trg_bookings_overlap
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

CREATE TRIGGER trg_booking_status
BEFORE UPDATE OF status ON bookings
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION check_booking_status();