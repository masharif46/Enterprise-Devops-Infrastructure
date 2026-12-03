from fastapi.testclient import TestClient
from app import app

client = TestClient(app)


def test_health_and_readiness():
    assert client.get("/health").json() == {"status": "ok"}
    assert client.get("/ready").json() == {"status": "ready"}


def test_index():
    result = client.get("/")
    assert result.status_code == 200
    assert result.json()["service"] == "portfolio-api"
    assert "instance" in result.json()


def test_metrics_and_bounded_route_labels():
    client.get("/health")
    assert client.get("/does-not-exist/123").status_code == 404
    metrics = client.get("/metrics")
    assert metrics.status_code == 200
    assert "portfolio_http_requests_total" in metrics.text
    assert "portfolio_http_request_duration_seconds_bucket" in metrics.text
    assert 'route="unmatched"' in metrics.text
    assert "/does-not-exist/123" not in metrics.text
    assert "text/plain" in metrics.headers["content-type"]
