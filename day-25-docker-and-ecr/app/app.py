"""Day 25: container app. Reads settings from environment variables (12-factor)."""
import os
import socket

from flask import Flask, jsonify

app = Flask(__name__)
VERSION = os.environ.get("APP_VERSION", "dev")
COLOR = os.environ.get("APP_COLOR", "#232f3e")


@app.get("/health")
def health():
    return jsonify(status="ok", version=VERSION)


@app.get("/")
def index():
    return (
        f"<body style='background:{COLOR};color:white;font-family:sans-serif'>"
        f"<h1>AWS Zero to Hero, Day 25</h1>"
        f"<p>Version {VERSION} on container {socket.gethostname()}</p></body>"
    )
