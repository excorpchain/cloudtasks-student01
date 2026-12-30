"""Локальное наблюдение CloudTasks: журнал JSONL, окно метрик и оповещения."""
import argparse
from datetime import datetime, timezone
from http.client import HTTPConnection, HTTPException
import json
from statistics import mean
from time import monotonic, sleep


def probe(port=8080):
    connection = HTTPConnection("127.0.0.1", port, timeout=2)
    started = monotonic()
    status = None
    try:
        connection.request("GET", "/health")
        with connection.getresponse() as response:
            status = response.status
            body = response.read(4097) if status == 200 else b""
        if status != 200:
            reason = "http_status"
        elif len(body) > 4096:
            reason = "invalid_body"
        else:
            try:
                data = json.loads(body)
            except (ValueError, UnicodeError):
                data = None
            reason = None if isinstance(data, dict) and data.get("status") == "ok" else "invalid_body"
    except TimeoutError:
        reason = "timeout"
    except (OSError, HTTPException):
        reason = "transport"
    finally:
        connection.close()
    return {"ok": reason is None, "status": status, "reason": reason,
            "latency_ms": round((monotonic() - started) * 1000, 3)}


def emit(event, level="INFO", **fields):
    print(json.dumps({"ts_utc": datetime.now(timezone.utc).isoformat(timespec="milliseconds"),
                      "level": level, "event": event, **fields}, ensure_ascii=False),
          flush=True)


def observe(port, samples, interval, threshold):
    streak = failures = 0
    alert_active = False
    successes = []
    for index in range(1, samples + 1):
        data = probe(port)
        if data["ok"]:
            successes.append(data["latency_ms"])
            streak = 0
        else:
            streak += 1
            failures += 1
        emit("PROBE", "INFO" if data["ok"] else "WARNING",
             sample=index, port=port, fail_streak=streak, **data)
        if not alert_active and streak >= threshold:
            alert_active = True
            emit("ALERT", "WARNING", sample=index, port=port, fail_streak=streak,
                 threshold=threshold)
        elif alert_active and data["ok"]:
            alert_active = False
            emit("RECOVERY", sample=index, port=port)
        if index < samples:
            sleep(interval)
    emit("SUMMARY", port=port, samples=samples, successes=len(successes), failures=failures,
         success_pct=round(100 * len(successes) / samples, 2),
         mean_ok_ms=round(mean(successes), 3) if successes else None,
         alert_active=alert_active)
    return int(failures > 0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--samples", type=int, default=5)
    parser.add_argument("--interval", type=float, default=1.0)
    parser.add_argument("--threshold", type=int, default=2)
    args = parser.parse_args()
    if not (1 <= args.port <= 65535 and 1 <= args.samples <= 60
            and 0.2 <= args.interval <= 10 and 1 <= args.threshold <= args.samples):
        parser.error("Порт: 1–65535; пробы: 1–60; интервал: 0,2–10 с; порог: 1–число проб.")
    return observe(args.port, args.samples, args.interval, args.threshold)


if __name__ == "__main__":
    raise SystemExit(main())
