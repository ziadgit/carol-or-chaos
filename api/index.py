"""Vercel Python runtime entrypoint.

Hy is imported first to install the .hy import hook. Routing is intentionally
kept here: Vercel sees a normal FastAPI app, while the game logic stays Lisp.
"""
import hy  # noqa: F401
import sys
from pathlib import Path
from fastapi import FastAPI

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from carol import webapp  # noqa: E402

app = FastAPI(title="Carol or Chaos", version="1.0")
app.add_api_route("/api/health", webapp.get_health, methods=["GET"])
app.add_api_route("/api/stats", webapp.get_stats, methods=["GET"])
app.add_api_route("/api/verse", webapp.get_verse, methods=["GET"])
