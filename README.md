# Hotel DB — курсовой проект по базам данных

Информационная система отеля на PostgreSQL + FastAPI. Покрывает бронирование,
управление номерным фондом, персоналом, уборкой и аналитические отчёты.

## Стек

- **PostgreSQL 17** — СУБД, схемы `public` (рабочие данные) и `benchmark` (нагрузка для оптимизации)
- **Docker Compose** — воспроизводимый запуск БД
- **FastAPI + SQLAlchemy 2.0** — REST API
- **pytest + httpx** — тесты API (CRUD, бизнес-операции, транзакции, отчёты)
- **SQL-скрипты** — тесты ограничений и демонстрация конкурентного доступа

## Серверная логика PostgreSQL

Таблицы создаются в `db/init/01_schema.sql` и `db/init/05_audit.sql`, а функции и триггеры собраны в `db/init/06_server_logic.sql`. Этот файл выполняется после загрузки демоданных и проверяет их на пересечения тем же правилом, которое используют триггеры. Права приложения применяются следующим скриптом `db/init/09_app_role.sql`.

Чтобы обновить функции и триггеры в ранее созданной базе, выполните команду от имени администратора из `DB_USER`. Замените `YOUR_DB_USER` на имя этого пользователя.

```powershell
docker compose exec db psql -U YOUR_DB_USER -d hotel -v ON_ERROR_STOP=1 -1 `
  -f /docker-entrypoint-initdb.d/06_server_logic.sql `
  -f /docker-entrypoint-initdb.d/09_app_role.sql
```

## Быстрый старт

### 1. Клонировать репозиторий

```bash
git clone <url>
cd db_cw_hotel
```

### 2. Создать .env и зависимости
В корне проекта (рядом с docker-compose.yml):

```bash
Copy-Item .env.example .env
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Для приложения — .env с DATABASE_URL (см. app/config.py):
```bash
DATABASE_URL=postgresql+psycopg://hotel_app:${HOTEL_APP_PASSWORD}@127.0.0.1:5433/hotel
```

### 3. Поднять БД
```bash
docker compose up -d --wait db
```

### 4. Запустить API
```bash
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload
```

### 5. Проверка оптимизации до и после индексирования

Укажите в `.env` `TEST_ADMIN_DATABASE_URL` для базы с демоданными. Из корня проекта:

```powershell
.\.venv\Scripts\python.exe -X utf8 db/benchmark/run_benchmark.py
```

Скрипт пересоздаёт отдельную схему `benchmark` через `benchmark.sql`, выполняет `VACUUM (ANALYZE)` для исходных таблиц и запускает три запроса из `explains.sql`. Для каждого выполняются два прогревочных и семь измеряемых запусков. Затем применяются `indexes.sql` и `ANALYZE`, после чего те же запросы выполняются на том же наборе данных. Все измеренные планы сохраняются в `before_A/B/C.txt` и `after_A/B/C.txt`.

Для запроса A используется составной индекс по датам и статусу. Для B и C созданы частичные покрывающие индексы по дате заезда и идентификатору клиента соответственно. Они содержат `id` бронирования через `INCLUDE`, а их предикат охватывает статусы, которые используются в обоих отчётах. Это позволяет планировщику выбрать `Index Only Scan`. Предварительный `VACUUM` актуализирует карту видимости страниц до обеих серий замеров.

В сравнительной таблице используются медианы `Execution Time` семи запусков. Алгоритмы соединения и сканирования таблицы `bookings` берутся из плана с временем, ближайшим к медиане. Для повторного формирования таблицы по сохранённым результатам:

```powershell
.\.venv\Scripts\python.exe -X utf8 db/benchmark/create_benchmark_table.py
```

### 6. Пакетная загрузка клиентов

Из корня проекта после запуска БД и настройки `.env`:

```powershell
.\.venv\Scripts\python.exe -X utf8 -m app.import_clients db/import/clients_valid.csv
```

Импорт принимает CSV в кодировке UTF-8 с разделителем `,`.
Обязательные столбцы — `email`, `first_name`, `last_name`. Столбцы `phone` и `passport` необязательные, пустые значения преобразуются в `NULL`.

Сначала весь файл проверяется через существующую схему `ClientWrite`, включая дубликаты email и паспорта внутри файла. Затем выполняется пакетная вставка через SQLAlchemy в одной транзакции. PostgreSQL проверяет уникальность, в том числе при параллельных вставках. Если хотя бы одна строка конфликтует с существующими данными, вся транзакция откатывается. Успешный импорт выводит количество загруженных клиентов, ошибочный — причину и номера конфликтных строк, если их удалось определить.

Проверка обработки некорректных данных:

```powershell
.\.venv\Scripts\python.exe -X utf8 -m app.import_clients db/import/clients_invalid.csv
```

Повторный запуск импорта корректного файла после успешной загрузки также завершится ошибкой из-за дубликатов. Пароли и параметры подключения берутся из существующей настройки `DATABASE_URL`.

### 7. Автоматические тесты

Укажите в `.env` адреса `DATABASE_URL` и `TEST_ADMIN_DATABASE_URL` одной тестовой базы с демоданными. Общий прогон включает проверки API и SQL-скрипт `db/tests/constraints_test.sql`.

```powershell
.\.venv\Scripts\python.exe -m dotenv run -- .\.venv\Scripts\python.exe -m pytest db/tests -q
```

Для отдельного прогона SQL-проверок с сообщениями PostgreSQL:

```powershell
.\.venv\Scripts\python.exe -m dotenv run -- .\.venv\Scripts\python.exe -m pytest db/tests/test_constraints.py -q -rP
```

## Вклад каждого из участников команды:
### Ефремова Виктория - проектирование и создание базы данных, проектирование и создание API 
### Скворцов Юрий - реализация серверной логики, проверка оптимизации и производительности, реализация пакетной загрузки
