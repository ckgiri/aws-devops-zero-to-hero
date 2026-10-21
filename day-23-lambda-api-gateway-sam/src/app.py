"""Day 23: notes API. One function handles three routes of an HTTP API (payload v2.0)."""
import json
import os
import time
import uuid

import boto3

_table = None


def table():
    """Create the client once per execution environment, reused across warm invocations."""
    global _table
    if _table is None:
        _table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])
    return _table


def response(status: int, body) -> dict:
    return {
        "statusCode": status,
        "headers": {"content-type": "application/json"},
        "body": json.dumps(body, default=str),
    }


def create_note(event) -> dict:
    try:
        payload = json.loads(event.get("body") or "{}")
    except json.JSONDecodeError:
        return response(400, {"error": "body must be JSON"})
    text = str(payload.get("text", "")).strip()
    if not text or len(text) > 1000:
        return response(400, {"error": "text is required, up to 1000 characters"})
    note = {"id": str(uuid.uuid4()), "text": text, "created_at": int(time.time())}
    table().put_item(Item=note)
    return response(201, note)


def get_note(event) -> dict:
    note_id = event["pathParameters"]["id"]
    item = table().get_item(Key={"id": note_id}).get("Item")
    return response(200, item) if item else response(404, {"error": "not found"})


def list_notes(_event) -> dict:
    items = table().scan(Limit=25).get("Items", [])  # fine for a demo; use Query in real apps
    return response(200, {"notes": items})


ROUTES = {
    "POST /notes": create_note,
    "GET /notes/{id}": get_note,
    "GET /notes": list_notes,
}


def handler(event, _context):
    route = ROUTES.get(event.get("routeKey", ""))
    if route is None:
        return response(404, {"error": "unknown route"})
    return route(event)
