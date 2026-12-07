-- Подготовка. Выполнить один раз и зафиксировать.
CREATE TABLE demo_reservation_race (
    room_id integer NOT NULL,
    stay_date date NOT NULL
);

-- Этот блок выполнить в обоих независимых подключениях.
BEGIN ISOLATION LEVEL READ COMMITTED;

SELECT count(*) AS existing_reservations
FROM demo_reservation_race
WHERE room_id = 8 AND stay_date = DATE '2099-12-10';

-- Остановись здесь, пока оба подключения не получат 0.

INSERT INTO demo_reservation_race (room_id, stay_date)
VALUES (8, DATE '2099-12-10');

COMMIT;

-- Проверка после фиксации обеих транзакций.
SELECT count(*) AS saved_reservations
FROM demo_reservation_race
WHERE room_id = 8 AND stay_date = DATE '2099-12-10';