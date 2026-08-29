from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from datetime import datetime
import json
import os

HOST = "0.0.0.0"
PORT = 8080

FORCE_ERROR = os.getenv("SFC_FORCE_ERROR", "false").lower() == "true"


class SFCHandler(BaseHTTPRequestHandler):

    def send_json(self, status_code, payload):
        body = json.dumps(
            payload,
            ensure_ascii=False,
            indent=2
        ).encode("utf-8")

        self.send_response(status_code)
        self.send_header(
            "Content-Type",
            "application/json; charset=utf-8"
        )
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()

        self.wfile.write(body)

    def do_GET(self):

        if self.path == "/":
            html = """
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Pannon Manufacturing - SFC</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            max-width: 800px;
            margin: 50px auto;
            background: #f4f4f4;
        }

        .panel {
            background: white;
            padding: 30px;
            border-radius: 8px;
        }

        .online {
            font-weight: bold;
        }
    </style>
</head>
<body>

<div class="panel">

<h1>Pannon Manufacturing Kft.</h1>

<h2>Shop Floor Control</h2>

<p><strong>Production line:</strong> LINE-01</p>
<p><strong>Work order:</strong> WO-2026-0001</p>
<p><strong>Product:</strong> PM-100</p>
<p><strong>Status:</strong> <span class="online">READY</span></p>

<hr>

<p>SFC Mock Service is running.</p>

</div>

</body>
</html>
"""

            body = html.encode("utf-8")

            self.send_response(200)
            self.send_header(
                "Content-Type",
                "text/html; charset=utf-8"
            )
            self.send_header(
                "Content-Length",
                str(len(body))
            )
            self.end_headers()

            self.wfile.write(body)
            return

        if self.path == "/health":
            self.send_json(
                200,
                {
                    "service": "PANNON-SFC",
                    "status": "ONLINE",
                    "server": "SFC-MOCK",
                    "timestamp": datetime.now().isoformat()
                }
            )
            return

        if self.path == "/api/status":
            self.send_json(
                200,
                {
                    "line": "LINE-01",
                    "workOrder": "WO-2026-0001",
                    "product": "PM-100",
                    "operator": None,
                    "status": "READY"
                }
            )
            return

        if self.path == "/api/error":
            if FORCE_ERROR:
                self.send_json(
                    500,
                    {
                        "service": "PANNON-SFC",
                        "status": "ERROR",
                        "errorCode": "SFC-500",
                        "message": "Internal SFC application error"
                    }
                )
            else:
                self.send_json(
                    200,
                    {
                        "service": "PANNON-SFC",
                        "status": "OK",
                        "message": "SFC operation completed successfully"
                    }
                )

            return

        self.send_json(
            404,
            {
                "status": "NOT_FOUND",
                "path": self.path
            }
        )

    def log_message(self, format, *args):
        print(
            f"[{datetime.now().strftime('%Y-%m-%d %H:%M:%S')}] "
            f"{self.client_address[0]} - {format % args}",
            flush=True
        )


if __name__ == "__main__":
    server = ThreadingHTTPServer((HOST, PORT), SFCHandler)
    server.daemon_threads = True

    print("======================================", flush=True)
    print(" PANNON MANUFACTURING - SFC MOCK", flush=True)
    print("======================================", flush=True)
    print(f"Listening on port {PORT}", flush=True)
    print("Health:  /health", flush=True)
    print("Status:  /api/status", flush=True)
    print("Error:   /api/error", flush=True)
    print("======================================", flush=True)

    server.serve_forever()
