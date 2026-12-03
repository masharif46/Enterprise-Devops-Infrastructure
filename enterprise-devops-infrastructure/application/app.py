import os
import time
from fastapi import FastAPI, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

app = FastAPI(title="Portfolio Infrastructure API", version="1.0.0")
REQUESTS = Counter("portfolio_http_requests", "HTTP requests", ["method", "route", "status"])
LATENCY = Histogram("portfolio_http_request_duration_seconds", "Request latency", ["route"])


@app.middleware("http")
async def observe(request: Request, call_next):
    if request.url.path == "/metrics":
        return await call_next(request)
    start = time.perf_counter()
    status = "500"
    try:
        response = await call_next(request)
        status = str(response.status_code)
        return response
    finally:
        route = getattr(request.scope.get("route"), "path", "unmatched")
        REQUESTS.labels(request.method, route, status).inc()
        LATENCY.labels(route).observe(time.perf_counter() - start)


@app.get("/")
def index():
    return {"service": "portfolio-api", "version": os.getenv("APP_VERSION", "dev"),
            "instance": os.getenv("HOSTNAME", "local")}


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/ready")
def ready():
    # Stateless service: no database or external dependency is required.
    return {"status": "ready"}


@app.get("/metrics", include_in_schema=False)
def metrics():
    return Response(generate_latest(), headers={"Content-Type": CONTENT_TYPE_LATEST})
