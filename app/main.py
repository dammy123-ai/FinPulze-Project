import os
import psycopg2
from fastapi import FastAPI
from fastapi.responses import HTMLResponse, JSONResponse

app = FastAPI(title="FinPulze Payments")


def db_ok() -> bool:
    try:
        conn = psycopg2.connect(os.environ["DATABASE_URL"], connect_timeout=3)
        conn.close()
        return True
    except Exception:
        return False


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/db-check")
def db_check():
    if db_ok():
        return {"database": "connected"}
    return JSONResponse({"database": "unreachable"}, status_code=503)


@app.get("/", response_class=HTMLResponse)
def dashboard():
    db = "Connected" if db_ok() else "Unreachable"
    gw = "Configured" if os.environ.get("PAYMENT_GATEWAY_SECRET") else "Missing"
    return f"""
    <html>
    <head><title>FinPulze Dashboard</title></head>
    <body style="font-family:sans-serif;max-width:640px;margin:60px auto">
      <h1>FinPulze Payments Dashboard v2</h1>
      <p>Multi-currency gateway: USD, CAD, GHS, NGN</p>
      <ul>
        <li>API status: <b>Online</b></li>
        <li>Database: <b>{db}</b></li>
        <li>Payment gateway secret: <b>{gw}</b></li>
      </ul>
    </body>
    </html>
    """
