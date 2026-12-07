import json
import os
import uuid
from decimal import Decimal

import boto3

table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])


def _default(o):
    if isinstance(o, Decimal):
        return int(o) if o % 1 == 0 else float(o)
    raise TypeError


def _resp(status, body):
    return {
        "statusCode": status,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body, default=_default),
    }


def handler(event, context):
    route = event["routeKey"]

    try:
        if route == "POST /items":
            item = json.loads(event.get("body") or "{}")
            item.setdefault("id", str(uuid.uuid4()))
            table.put_item(Item=item)
            return _resp(201, item)

        if route == "GET /items":
            return _resp(200, table.scan().get("Items", []))

        if route == "GET /items/{id}":
            item_id = event["pathParameters"]["id"]
            item = table.get_item(Key={"id": item_id}).get("Item")
            return _resp(200, item) if item else _resp(404, {"message": "Not found"})

        if route == "DELETE /items/{id}":
            table.delete_item(Key={"id": event["pathParameters"]["id"]})
            return _resp(200, {"message": "Deleted"})

        return _resp(404, {"message": "Route not found"})

    except Exception as e:
        print(f"Error: {e}")
        return _resp(500, {"message": "Internal error"})
