CREATE TABLE season_prices (
    id SERIAL PRIMARY KEY,
    room_id INT NOT NULL,
    price NUMERIC(10, 2) NOT NULL CHECK (price > 0),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CONSTRAINT fk_room_id
        FOREIGN KEY (room_id)
        REFERENCES rooms(id) ON DELETE RESTRICT,
    CHECK (end_date > start_date)
);

ALTER TABLE rooms
    ADD COLUMN is_season_price BOOLEAN NOT NULL DEFAULT FALSE;