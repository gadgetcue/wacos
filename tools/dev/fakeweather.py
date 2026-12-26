#!/usr/bin/env python3
"""Stands in for Open-Meteo in tests, where the real service cannot be reached. Build and test tool only.
Run it, then start Weather with WACOS_WEATHER_API=http://127.0.0.1:8765/forecast WACOS_WEATHER_GEO=.../search WACOS_WEATHER_AIR=.../air"""
import datetime, json, math
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlparse

PLACES = {"london": (51.51, -0.13, "England", "United Kingdom", 0), "tokyo": (35.68, 139.69, "Tokyo", "Japan", 32400), "mumbai": (19.07, 72.88, "Maharashtra", "India", 19800),
          "reykjavik": (64.15, -21.94, "Capital Region", "Iceland", 0), "new york": (40.71, -74.01, "New York", "United States", -18000)}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        u = urlparse(self.path); q = parse_qs(u.query)
        if u.path == "/search":
            name = q.get("name", [""])[0].lower()
            out = {"results": [{"name": k.title(), "latitude": v[0], "longitude": v[1], "admin1": v[2], "country": v[3]} for k, v in PLACES.items() if k.startswith(name)]}
        elif u.path == "/air":
            out = {"current": {"us_aqi": 20 + int(abs(float(q["latitude"][0])) * 2)}}
        else:
            lat, lon = float(q["latitude"][0]), float(q["longitude"][0])
            off = next((v[4] for v in PLACES.values() if abs(v[0] - lat) < 0.1), 0)
            now = (datetime.datetime.utcnow() + datetime.timedelta(seconds=off)).replace(minute=0, second=0, microsecond=0)
            base = 30 - abs(lat) * 0.45
            code = 0 if lat < 25 else 61 if lat < 45 else 3 if lat < 60 else 73
            hours = [now + datetime.timedelta(hours=i) for i in range(25)]
            day = lambda t: 1 if 6 <= t.hour < 18 else 0
            days = [now.date() + datetime.timedelta(days=i) for i in range(10)]
            out = {"utc_offset_seconds": off,
                   "current": {"time": now.strftime("%Y-%m-%dT%H:%M"), "temperature_2m": round(base, 1), "apparent_temperature": round(base - 2.4, 1), "relative_humidity_2m": 64, "weather_code": code,
                               "is_day": day(now), "wind_speed_10m": 14.2, "wind_gusts_10m": 31.0, "wind_direction_10m": 230, "surface_pressure": 1012.4, "visibility": 16000, "dew_point_2m": round(base - 6, 1), "uv_index": 4.2, "precipitation": 0.2},
                   "hourly": {"time": [h.strftime("%Y-%m-%dT%H:%M") for h in hours], "temperature_2m": [round(base + 4 * math.sin((h.hour - 9) / 24 * 2 * math.pi), 1) for h in hours],
                              "weather_code": [code if i % 5 else 2 for i in range(25)], "precipitation_probability": [(i * 13) % 90 for i in range(25)], "is_day": [day(h) for h in hours]},
                   "daily": {"time": [d.isoformat() for d in days], "weather_code": [[0, 2, 61, 3, 95, 71, 45, 1, 80, 2][i] for i in range(10)],
                             "temperature_2m_max": [round(base + 3 + 3 * math.sin(i), 1) for i in range(10)], "temperature_2m_min": [round(base - 5 + 2 * math.cos(i), 1) for i in range(10)],
                             "precipitation_probability_max": [(i * 23) % 100 for i in range(10)], "precipitation_sum": [round((i * 1.7) % 9, 1) for i in range(10)],
                             "sunrise": [d.isoformat() + "T06:52" for d in days], "sunset": [d.isoformat() + "T17:41" for d in days], "uv_index_max": [5.5] * 10}}
        body = json.dumps(out).encode()
        self.send_response(200); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)

HTTPServer(("127.0.0.1", 8765), H).serve_forever()
