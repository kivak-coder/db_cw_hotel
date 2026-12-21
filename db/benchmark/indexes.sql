-- A: поиск бронирований по пересечению дат и статусу.
CREATE INDEX idx_bench_bookings_dates_status
    ON benchmark.bookings (check_in_date, check_out_date, status);

-- B: отбор бронирований за период. INCLUDE хранит id для соединения
-- с booking_rooms, а предикат исключает статусы, не участвующие в отчёте.
CREATE INDEX idx_bench_bookings_active_dates
    ON benchmark.bookings (check_in_date) INCLUDE (id)
    WHERE status IN ('confirmed', 'checked_in', 'checked_out');

-- C: подсчёт бронирований по клиентам. Идентификаторы брони доступны
-- непосредственно в индексе для COUNT(b.id).
CREATE INDEX idx_bench_bookings_client
    ON benchmark.bookings (client_id) INCLUDE (id)
    WHERE status IN ('confirmed', 'checked_in', 'checked_out');

ANALYZE benchmark.bookings;
ANALYZE benchmark.booking_rooms;
ANALYZE benchmark.rooms;
ANALYZE benchmark.room_types;
ANALYZE benchmark.clients;
