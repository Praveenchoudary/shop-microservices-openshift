import json, os, socket, urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

SERVICE = os.environ.get("SERVICE", "users")
DATA = {
    "users": [{"id": 1, "name": "Asha"}, {"id": 2, "name": "Ravi"}, {"id": 3, "name": "Meera"}],
    "products": [{"id": 1, "name": "Laptop", "price": 900},
                 {"id": 2, "name": "Phone", "price": 500},
                 {"id": 3, "name": "Headset", "price": 80}],
}
ORDERS = [{"id": 101, "user_id": 1, "product_id": 2},
          {"id": 102, "user_id": 2, "product_id": 1},
          {"id": 103, "user_id": 3, "product_id": 3}]


def fetch(url):
    with urllib.request.urlopen(url, timeout=3) as r:
        return json.load(r)["data"]


def payload():
    if SERVICE == "orders":
        users = {u["id"]: u["name"] for u in fetch("http://users:8080/")}
        prods = {p["id"]: p for p in fetch("http://products:8080/")}
        return [{"id": o["id"], "user": users.get(o["user_id"]),
                 "product": prods[o["product_id"]]["name"],
                 "price": prods[o["product_id"]]["price"]} for o in ORDERS]
    return DATA[SERVICE]


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/healthz":
            body, code, ctype = b"ok", 200, "text/plain"
        else:
            ctype = "application/json"
            try:
                body = json.dumps({"service": SERVICE, "pod": socket.gethostname(),
                                   "data": payload()}).encode()
                code = 200
            except Exception as e:
                body = json.dumps({"service": SERVICE, "pod": socket.gethostname(),
                                   "error": str(e)}).encode()
                code = 502
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
