#!/usr/bin/env python3
"""Screenshots of the built web app at phone size (390x844).

Usage:
  1. flutter build web --release --base-href /crm/
  2. cp -r app/build/web /tmp/serve/crm
  3. python3 -m http.server 8099 --directory /tmp/serve
  4. google-chrome --headless=new --disable-gpu --no-sandbox \
       --remote-debugging-port=9250 --user-data-dir=/tmp/chrome-qa about:blank
  5. pip install websocket-client && python3 scripts/qa-phone-screenshots.py

Screenshots land in /downloads (change SHOTS below).
"""
import base64
import json
import time
import urllib.request

from websocket import create_connection

PORT = 9250
BASE = "http://127.0.0.1:8099/crm/"
SHOTS = "/downloads"


def connect():
    for _ in range(20):
        try:
            targets = json.load(urllib.request.urlopen(f"http://127.0.0.1:{PORT}/json"))
            for t in targets:
                if t["type"] == "page":
                    return create_connection(t["webSocketDebuggerUrl"], timeout=60)
        except Exception:
            time.sleep(0.5)
    raise SystemExit("no chrome page on port %d" % PORT)


ws = connect()
seq = [0]


def cmd(method, params=None):
    seq[0] += 1
    ws.send(json.dumps({"id": seq[0], "method": method, "params": params or {}}))
    while True:
        msg = json.loads(ws.recv())
        if msg.get("id") == seq[0]:
            return msg


def js(expression):
    result = cmd("Runtime.evaluate", {"expression": expression, "returnByValue": True})
    return result.get("result", {}).get("result", {}).get("value")


def shot(name):
    data = cmd("Page.captureScreenshot", {"format": "png"})["result"]["data"]
    open(f"{SHOTS}/{name}.png", "wb").write(base64.b64decode(data))


def tap(x, y):
    cmd("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": x, "y": y}]})
    time.sleep(0.09)
    cmd("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})


def go(url, wait=7):
    cmd("Page.navigate", {"url": url})
    time.sleep(wait)


cmd("Page.enable")
cmd("Runtime.enable")
cmd("Emulation.setDeviceMetricsOverride",
    {"width": 390, "height": 844, "deviceScaleFactor": 2, "mobile": True})
cmd("Emulation.setTouchEmulationEnabled", {"enabled": True, "maxTouchPoints": 5})

go(BASE + "?tab=dashboard", 9)
js("localStorage['nexus_crm_session_v1']='u-admin'; localStorage['nexus_crm_theme_v1']='dark';")

for tab in ("dashboard", "pipeline", "contacts", "tasks"):
    go(BASE + "?tab=" + tab, 6)
    shot("qa-" + tab)

js("localStorage['nexus_crm_theme_v1']='light';")
go(BASE + "?tab=dashboard", 6)
shot("qa-dashboard-light")
go(BASE + "#/users", 6)
shot("qa-users")

# Note: Flutter renders text fields on a canvas, so synthetic typing does not
# reach them in headless Chrome. Check typing by hand on a real phone.
print("done")
