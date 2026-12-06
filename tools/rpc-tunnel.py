#!/usr/bin/env python3
"""Local TCP tunnel: 127.0.0.1:443 -> rpc.onyx.testnets.gno.land:443 via the
egress CONNECT proxy from the HTTPS_PROXY env var.

Why: gnokey's RPC client (tm2) dials the remote directly and ignores proxy
env vars, and this VM can only egress through the HTTP CONNECT proxy.
With an /etc/hosts entry pointing rpc.onyx.testnets.gno.land at 127.0.0.1,
gnokey's TLS runs end-to-end through this tunnel (SNI + cert stay correct).

No credentials are stored in this file; the proxy URL is read from the
environment at runtime.
"""
import os
import socket
import sys
import threading
from urllib.parse import urlparse

TARGET_HOST = "rpc.onyx.testnets.gno.land"
TARGET_PORT = 443
LISTEN_HOST = "127.0.0.1"
LISTEN_PORT = 443


def proxy_parts():
    raw = os.environ.get("HTTPS_PROXY") or os.environ.get("https_proxy")
    if not raw:
        sys.exit("HTTPS_PROXY not set")
    u = urlparse(raw)
    auth = ""
    if u.username:
        import base64

        creds = f"{u.username}:{u.password or ''}".encode()
        auth = "Proxy-Authorization: Basic " + base64.b64encode(creds).decode() + "\r\n"
    return u.hostname, u.port or 3128, auth


def pipe(src, dst):
    try:
        while True:
            data = src.recv(65536)
            if not data:
                break
            dst.sendall(data)
    except OSError:
        pass
    finally:
        for s in (src, dst):
            try:
                s.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass


def handle(client):
    phost, pport, auth = proxy_parts()
    upstream = socket.create_connection((phost, pport), timeout=30)
    req = (
        f"CONNECT {TARGET_HOST}:{TARGET_PORT} HTTP/1.1\r\n"
        f"Host: {TARGET_HOST}:{TARGET_PORT}\r\n"
        f"{auth}\r\n"
    ).encode()
    upstream.sendall(req)
    buf = b""
    while b"\r\n\r\n" not in buf:
        chunk = upstream.recv(4096)
        if not chunk:
            client.close()
            upstream.close()
            return
        buf += chunk
    status = buf.split(b"\r\n", 1)[0]
    if b" 200 " not in status:
        sys.stderr.write(f"CONNECT failed: {status!r}\n")
        client.close()
        upstream.close()
        return
    t = threading.Thread(target=pipe, args=(client, upstream), daemon=True)
    t.start()
    pipe(upstream, client)
    client.close()
    upstream.close()


def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((LISTEN_HOST, LISTEN_PORT))
    srv.listen(50)
    sys.stderr.write(f"tunnel listening on {LISTEN_HOST}:{LISTEN_PORT} -> {TARGET_HOST}:{TARGET_PORT}\n")
    while True:
        client, _ = srv.accept()
        threading.Thread(target=handle, args=(client,), daemon=True).start()


if __name__ == "__main__":
    main()
