import http.server
import subprocess
import urllib.parse
import urllib.request

VALHALLA_STATUS_URL = "http://localhost:8002/status"
HEALTH_PORT = 8080


class HealthHandler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = urllib.parse.urlparse(self.path).path
        if path == "/livez":
            self._handle_livez()
        elif path == "/readyz":
            self._handle_readyz()
        elif path == "/healthz":
            # Kube-style name; same as readyz (Valhalla serving /status)
            self._handle_readyz()
        else:
            self._respond(404, "not found")

    def _handle_livez(self):
        """Process is alive if valhalla_service is running."""
        result = subprocess.run(
            ["pgrep", "-f", "valhalla_service"],
            capture_output=True,
        )
        if result.returncode == 0:
            self._respond(200, "ok")
        else:
            self._respond(503, "valhalla_service not running")

    def _handle_readyz(self):
        """Ready when Valhalla responds to /status."""
        try:
            req = urllib.request.urlopen(VALHALLA_STATUS_URL, timeout=3)
            if req.status == 200:
                self._respond(200, "ok")
            else:
                self._respond(503, f"valhalla returned {req.status}")
        except Exception as e:
            self._respond(503, str(e))

    def _respond(self, code, body):
        self.send_response(code)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(body.encode())

    def log_message(self, format, *args):
        pass


if __name__ == "__main__":
    server = http.server.HTTPServer(("0.0.0.0", HEALTH_PORT), HealthHandler)
    server.serve_forever()
