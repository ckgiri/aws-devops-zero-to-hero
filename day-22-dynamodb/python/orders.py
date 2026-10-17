"""Day 22: the same access patterns with Boto3.

Usage:
    python orders.py customer asha
    python orders.py pending
    python orders.py ship li ORDER#2026-07-05#1004
"""
import sys

import boto3
from boto3.dynamodb.conditions import Key
from botocore.exceptions import ClientError

table = boto3.resource("dynamodb").Table("aws30-orders")


def customer_orders(customer: str) -> list[dict]:
    response = table.query(
        KeyConditionExpression=Key("pk").eq(f"CUSTOMER#{customer}") & Key("sk").begins_with("ORDER#"),
        ScanIndexForward=False,
    )
    return response["Items"]


def pending_orders() -> list[dict]:
    items, kwargs = [], {
        "IndexName": "status-created_at",
        "KeyConditionExpression": Key("status").eq("PENDING"),
    }
    while True:  # follow pagination: one Query returns at most 1 MB
        response = table.query(**kwargs)
        items.extend(response["Items"])
        if "LastEvaluatedKey" not in response:
            return items
        kwargs["ExclusiveStartKey"] = response["LastEvaluatedKey"]


def ship(customer: str, order_sk: str) -> bool:
    try:
        table.update_item(
            Key={"pk": f"CUSTOMER#{customer}", "sk": order_sk},
            UpdateExpression="SET #s = :shipped",
            ConditionExpression="#s = :pending",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={":shipped": "SHIPPED", ":pending": "PENDING"},
        )
        return True
    except ClientError as err:
        if err.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return False
        raise


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else "pending"
    if command == "customer":
        for item in customer_orders(sys.argv[2]):
            print(item["sk"], item["status"], item["total"])
    elif command == "pending":
        for item in pending_orders():
            print(item["pk"], item["created_at"], item["total"])
    elif command == "ship":
        print("shipped" if ship(sys.argv[2], sys.argv[3]) else "not pending, nothing changed")
    else:
        sys.exit(__doc__)
