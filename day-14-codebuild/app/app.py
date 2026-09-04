"""Tiny Flask app built and tested by CodeBuild on Day 14."""
from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/")
def index():
    return "Hello from AWS Zero to Hero, Day 14\n"


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
