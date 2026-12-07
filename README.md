# Hotel DB — курсовой проект по базам данных

Информационная система отеля на PostgreSQL + FastAPI. Покрывает бронирование,
управление номерным фондом, персоналом, уборкой и аналитические отчёты.

## Стек

- **PostgreSQL 17** — СУБД, схемы `public` (рабочие данные) и `benchmark` (нагрузка для оптимизации)
- **Docker Compose** — воспроизводимый запуск БД
- **FastAPI + SQLAlchemy 2.0** — REST API
- **pytest + httpx** — тесты API (CRUD, бизнес-операции, транзакции, отчёты)
- **SQL-скрипты** — тесты ограничений и демонстрация конкурентного доступа

## Быстрый старт

### 1. Клонировать репозиторий

```bash
git clone <url>
cd db_cw_hotel
```

### 2. Создать .env
В корне проекта (рядом с docker-compose.yml):

```bash
DB_USER=hotel_admin
DB_PASSWORD=hotel_password
```

Для приложения — .env с DATABASE_URL (см. app/config.py):
```bash
DATABASE_URL=postgresql+psycopg://hotel_admin:hotel_password@localhost:5433/hotel
```

### 3. Поднять БД
```bash
docker compose up -d
docker compose logs db
```

### 4. Запустить API
```bash
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

### 5. Файлы для создания benchmark схемы и проверки оптимизации до и после индексирования
```bash
\i db/benchmark/benchmark.sql
\i db/benchmark/explains.sql
\i db/benchmark/indexes.sql
python benchmark_results/explain_compare.py #создаст сравнительную таблицу по результатам занесенным в файлы before_A/B/C и after A/B/C
```

### 6. Pytest Тесты
```bash
pytest tests/ -v
```

### 7. SQL-скрипты с тестами
```bash
tests/constraints_test.sql
```