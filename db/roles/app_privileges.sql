GRANT SELECT (id, email, first_name, last_name, phone),
      INSERT (email, first_name, last_name, phone, passport),
      UPDATE (email, first_name, last_name, phone, passport),
      DELETE
ON public.clients TO hotel_app;

GRANT SELECT (id, email, first_name, last_name, phone, position, salary),
      INSERT (email, first_name, last_name, phone, passport, position, salary),
      UPDATE (email, first_name, last_name, phone, passport, position, salary),
      DELETE
ON public.staff TO hotel_app;

GRANT SELECT,
      INSERT (name, price, capacity, description),
      UPDATE (name, price, capacity, description),
      DELETE
ON public.room_types TO hotel_app;

GRANT SELECT,
      INSERT (room_number, floor, area, room_type_id, status),
      UPDATE (room_number, floor, area, room_type_id, status),
      DELETE
ON public.rooms TO hotel_app;

GRANT SELECT,
      INSERT (room_id, staff_id, scheduled_at, status),
      UPDATE (room_id, staff_id, scheduled_at, status),
      DELETE
ON public.cleanings TO hotel_app;

GRANT SELECT,
      INSERT (client_id, check_in_date, check_out_date, status),
      UPDATE (client_id, check_in_date, check_out_date, status),
      DELETE
ON public.bookings TO hotel_app;

GRANT SELECT, INSERT, DELETE ON public.booking_rooms TO hotel_app;
GRANT SELECT (room_id, price, start_date, end_date) ON public.season_prices TO hotel_app;

GRANT USAGE ON SEQUENCE
    public.clients_id_seq,
    public.staff_id_seq,
    public.room_types_id_seq,
    public.rooms_id_seq,
    public.cleanings_id_seq,
    public.bookings_id_seq
TO hotel_app;

GRANT INSERT (booking_id, old_status, new_status, operation, changed_data)
ON public.bookings_audit TO hotel_app;

GRANT INSERT (room_id, old_status, new_status, operation, changed_data)
ON public.rooms_audit TO hotel_app;
