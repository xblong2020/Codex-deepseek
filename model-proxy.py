"""Rewrite Codex model names before forwarding requests to codex-relay."""

from http.server import BaseHTTPRequestHandler, HTTPServer
import json
import urllib.error
import urllib.request


RELAY_HOST = "http://127.0.0.1:4446"
LISTEN_PORT = 4445
NO_PROXY_OPENER = urllib.request.build_opener(urllib.request.ProxyHandler({}))

MODEL_MAP = {
    "gpt-5.4-mini": "deepseek-v4-flash",
    "gpt-5.4": "deepseek-v4-flash",
    "gpt-5.5": "deepseek-v4-pro",
    "gpt-5": "deepseek-v4-pro",
}

FORWARD_HEADERS = [
    "Content-Type",
    "Authorization",
    "Accept",
    "User-Agent",
    "X-Request-Id",
    "X-Api-Key",
]


class ProxyHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        content_length = int(self.headers.get("Content-Length", 0))
        body = self.rfile.read(content_length) if content_length > 0 else None

        if body and self.path in ("/v1/responses", "/v1/chat/completions"):
            try:
                data = json.loads(body)
                model = data.get("model", "")
                if model in MODEL_MAP:
                    new_model = MODEL_MAP[model]
                    print(f"[model-map] {model} -> {new_model}")
                    data["model"] = new_model
                    body = json.dumps(data).encode("utf-8")
            except json.JSONDecodeError:
                pass

        self._forward("POST", body)

    def do_GET(self):
        self._forward("GET", None)

    def _forward(self, method, body):
        target_url = f"{RELAY_HOST}{self.path}"
        req = urllib.request.Request(target_url, data=body, method=method)

        for header in FORWARD_HEADERS:
            value = self.headers.get(header)
            if value:
                req.add_header(header, value)

        try:
            with NO_PROXY_OPENER.open(req, timeout=120) as resp:
                self.send_response(resp.status)
                self.send_header(
                    "Content-Type", resp.headers.get("Content-Type", "application/json")
                )
                self.end_headers()
                self.wfile.write(resp.read())
        except urllib.error.HTTPError as exc:
            self.send_response(exc.code)
            self.end_headers()
            self.wfile.write(exc.read())
        except urllib.error.URLError as exc:
            self.send_response(502)
            self.end_headers()
            self.wfile.write(str(exc).encode("utf-8"))


if __name__ == "__main__":
    print(f"[model-proxy] Listening on http://127.0.0.1:{LISTEN_PORT}")
    print(f"[model-proxy] Forwarding to {RELAY_HOST}")
    print(f"[model-proxy] Model map: {MODEL_MAP}")
    server = HTTPServer(("127.0.0.1", LISTEN_PORT), ProxyHandler)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[model-proxy] Shutting down")
        server.shutdown()
