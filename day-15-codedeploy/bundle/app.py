"""App deployed by CodeDeploy on Day 15."""
import os

from flask import Flask, jsonify

app = Flask(__name__)
VERSION = os.environ.get("APP_VERSION", "v1")


@app.get("/health")
def health():
    return jsonify(status="ok", version=VERSION)


@app.get("/")
def index():
    return f"Hello from AWS Zero to Hero, Day 15 ({VERSION})\n"
