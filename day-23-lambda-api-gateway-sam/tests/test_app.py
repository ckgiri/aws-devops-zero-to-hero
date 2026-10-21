"""Unit tests with a fake table: no AWS account needed. Run: python -m pytest -q"""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "src"))
os.environ.setdefault("TABLE_NAME", "test")

import app  # noqa: E402


class FakeTable:
    def __init__(self):
        self.items = {}

    def put_item(self, Item):
        self.items[Item["id"]] = Item

    def get_item(self, Key):
        item = self.items.get(Key["id"])
        return {"Item": item} if item else {}

    def scan(self, Limit):
        return {"Items": list(self.items.values())[:Limit]}


def setup_function():
    app._table = FakeTable()


def test_create_and_get():
    created = app.handler({"routeKey": "POST /notes", "body": json.dumps({"text": "hello"})}, None)
    assert created["statusCode"] == 201
    note = json.loads(created["body"])

    fetched = app.handler({"routeKey": "GET /notes/{id}", "pathParameters": {"id": note["id"]}}, None)
    assert fetched["statusCode"] == 200
    assert json.loads(fetched["body"])["text"] == "hello"


def test_rejects_empty_text():
    result = app.handler({"routeKey": "POST /notes", "body": json.dumps({"text": "  "})}, None)
    assert result["statusCode"] == 400


def test_rejects_bad_json():
    result = app.handler({"routeKey": "POST /notes", "body": "{not json"}, None)
    assert result["statusCode"] == 400


def test_missing_note():
    result = app.handler({"routeKey": "GET /notes/{id}", "pathParameters": {"id": "nope"}}, None)
    assert result["statusCode"] == 404


def test_list():
    app.handler({"routeKey": "POST /notes", "body": json.dumps({"text": "a"})}, None)
    result = app.handler({"routeKey": "GET /notes"}, None)
    assert len(json.loads(result["body"])["notes"]) == 1
