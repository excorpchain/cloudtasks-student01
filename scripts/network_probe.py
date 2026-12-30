"""Учебная проверка DNS и TCP; не проверяет протокол, пароль или данные."""
import argparse
import json
import math
import re
import socket


def inspect_network(host: str, port: int, timeout: float = 2.0) -> dict:
    if not re.fullmatch(r"[A-Za-z0-9_.:-]{1,253}", host):
        raise ValueError("Укажите имя или IP без URL, пробелов и учётных данных")
    if isinstance(port, bool) or not isinstance(port, int) or not 1 <= port <= 65535:
        raise ValueError("Порт должен быть от 1 до 65535")
    if not math.isfinite(timeout) or not 0 < timeout <= 10:
        raise ValueError("Ожидание TCP должно быть больше 0 и не более 10 секунд")
    result = {"host": host, "port": port, "dns": "failed", "tcp": "not_checked"}
    try:
        addresses = socket.getaddrinfo(host, port, type=socket.SOCK_STREAM)
    except (OSError, UnicodeError):
        return result
    if not addresses:
        return result
    result["dns"] = "ok"
    result["tcp"] = "failed"
    for family, kind, protocol, _, address in addresses:
        try:
            with socket.socket(family, kind, protocol) as connection:
                connection.settimeout(timeout)
                connection.connect(address)
            result["tcp"] = "ok"
            return result
        except OSError:
            continue
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", required=True)
    parser.add_argument("--port", required=True, type=int)
    parser.add_argument("--timeout", type=float, default=2.0)
    args = parser.parse_args()
    try:
        result = inspect_network(args.host, args.port, args.timeout)
    except ValueError as exc:
        parser.error(str(exc))
    print(json.dumps(result, ensure_ascii=False))
    return 0 if result["tcp"] == "ok" else 1


if __name__ == "__main__":
    raise SystemExit(main())
