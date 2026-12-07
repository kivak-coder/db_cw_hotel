FROM python:3.13.18-slim-bookworm

WORKDIR /app

COPY requirements.txt .
RUN python -m pip install --no-cache-dir -r requirements.txt

COPY app/ ./app/
COPY db/queries/analytics1.sql ./db/queries/analytics1.sql
COPY db/queries/analytics2.sql ./db/queries/analytics2.sql

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
