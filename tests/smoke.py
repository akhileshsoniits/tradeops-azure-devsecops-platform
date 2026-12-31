"""Synthetic API integration checks; target only a local/authorized sandbox."""
import json, os, time, urllib.request, urllib.error, uuid
BASE = os.environ.get("TRADEOPS_URL", "http://127.0.0.1:8080").rstrip("/")
def request(path, data=None, expected=200):
    req = urllib.request.Request(BASE+path, data=None if data is None else json.dumps(data).encode(),
                                 headers={"Content-Type":"application/json"} if data is not None else {})
    try:
        with urllib.request.urlopen(req, timeout=10) as response:
            assert response.status == expected, (path, response.status, expected)
            assert response.headers.get('Cross-Origin-Resource-Policy') == 'same-origin', 'missing CORP header'
            return json.load(response)
    except urllib.error.HTTPError as error:
        assert error.code == expected, (path,error.code,expected)
        return {}
for attempt in range(60):
    try:
        request("/actuator/health/readiness"); break
    except (OSError, AssertionError):
        if attempt == 59: raise
        time.sleep(2)
before = request("/api/reports/summary")
trade = dict(id=str(uuid.uuid4()), symbol="DEMO", side="BUY", quantity=10, price=25.00)
# Dependencies may still be starting (same correlation/id on retry).
for attempt in range(20):
    try:
        result=request("/api/trades",trade); break
    except AssertionError:
        if attempt==19: raise
        time.sleep(2)
assert result["decision"]["accepted"] is True
request("/api/trades",trade)  # identical retry must not duplicate reporting
request("/api/trades",dict(trade,quantity=11),409)
rejected=dict(trade,id=str(uuid.uuid4()),quantity=1001)
assert request("/api/trades",rejected)["decision"]["accepted"] is False
request("/api/trades",dict(trade,quantity=0),400)
request("/api/reports/eod",{"businessSignedOff":False},409)
summary=request("/api/reports/eod",{"businessSignedOff":True})
assert summary["total"]==before["total"]+2 and summary["accepted"]==before["accepted"]+1
print("PASS: readiness, accept/reject, validation, idempotency, conflict, business sign-off and report summary")
