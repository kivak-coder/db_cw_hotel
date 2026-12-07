CREATE INDEX idx_bench_bookings_dates_status
    ON benchmark.bookings (check_in_date, check_out_date, status);

CREATE INDEX idx_bench_booking_rooms_room
    ON benchmark.booking_rooms (room_id);

CREATE INDEX idx_bench_bookings_client
    ON benchmark.bookings (client_id);

ANALYZE benchmark.bookings;
ANALYZE benchmark.booking_rooms;
ANALYZE benchmark.rooms;
ANALYZE benchmark.room_types;
ANALYZE benchmark.clients;