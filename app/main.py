import os
import secrets
import time
from contextlib import asynccontextmanager

import redis
from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import RedirectResponse, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
from psycopg_pool import ConnectionPool
from pydantic import BaseModel, HttpUrl

from app.tracing import setup_tracing

pool = ConnectionPool(os.environ["DATABASE_URL"], open=False, timeout=3)
cache = redis.Redis.from_url(
    os.getenv("REDIS_URL", "redis://127.0.0.1:6379/0"),
    decode_responses=True, socket_timeout=1,
)
TTL = int(os.getenv("CACHE_TTL", "3600"))


@asynccontextmanager
async def lifespan(_app):
    pool.open()
    yield
    pool.close()


app = FastAPI(title="linkly", lifespan=lifespan)

REQUESTS = Counter("linkly_requests_total", "HTTP requests", ["method", "route", "status"])
LATENCY = Histogram("linkly_request_seconds", "Request duration", ["route"])


@app.middleware("http")
async def record_metrics(request: Request, call_next):
    start = time.perf_counter()
    status = 500
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        # Route template, not the raw path, so short codes don't create new series
        route = getattr(request.scope.get("route"), "path", "unmatched")
        REQUESTS.labels(request.method, route, status).inc()
        LATENCY.labels(route).observe(time.perf_counter() - start)


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


setup_tracing(app)


class LinkIn(BaseModel):
    url: HttpUrl


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/readyz")
def readyz():
    try:
        with pool.connection() as conn:
            conn.execute("SELECT 1")
        cache.ping()
    except Exception:
        raise HTTPException(503, "dependency unavailable")
    return {"status": "ready"}


@app.post("/links", status_code=201)
def create_link(link: LinkIn):
    code = secrets.token_urlsafe(6)
    with pool.connection() as conn:
        conn.execute("INSERT INTO links (code, url) VALUES (%s, %s)", (code, str(link.url)))
    return {"code": code, "url": str(link.url)}


@app.get("/{code}")
def follow(code: str):
    try:
        url = cache.get(code)
    except redis.RedisError:
        url = None  # cache is optional; fall back to Postgres
    if not url:
        with pool.connection() as conn:
            row = conn.execute("SELECT url FROM links WHERE code = %s", (code,)).fetchone()
        if not row:
            raise HTTPException(404, "not found")
        url = row[0]
        try:
            cache.setex(code, TTL, url)
        except redis.RedisError:
            pass
    return RedirectResponse(url, status_code=307)
