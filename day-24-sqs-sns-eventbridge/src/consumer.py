"""Day 24: processes OrderPlaced events from SQS and reports partial batch failures.

Orders with "poison": true always fail, so you can watch them retry 3 times and land in the DLQ.
"""
import json
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def process(order: dict) -> None:
    if order.get("poison"):
        raise ValueError(f"cannot process order {order.get('orderId')}")
    logger.info("processed order", extra={"orderId": order["orderId"], "total": order["total"]})


def handler(event, _context):
    failures = []
    for record in event["Records"]:
        try:
            envelope = json.loads(record["body"])  # EventBridge event
            process(envelope["detail"])
        except Exception:  # noqa: BLE001 - report the message, keep the batch going
            logger.exception("failed message", extra={"messageId": record["messageId"]})
            failures.append({"itemIdentifier": record["messageId"]})
    # Only failed messages return to the queue; successful ones are deleted.
    return {"batchItemFailures": failures}
