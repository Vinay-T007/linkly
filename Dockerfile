FROM python:3.11-slim AS build
WORKDIR /app
RUN python -m venv /venv
COPY requirements.txt .
RUN /venv/bin/pip install --no-cache-dir -r requirements.txt && /venv/bin/pip uninstall -y pip setuptools

FROM python:3.11-slim
RUN pip uninstall -y pip setuptools wheel && useradd --system --uid 10001 linkly
WORKDIR /app
COPY --from=build /venv /venv
COPY app app
USER 10001
EXPOSE 8000
CMD ["/venv/bin/uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
