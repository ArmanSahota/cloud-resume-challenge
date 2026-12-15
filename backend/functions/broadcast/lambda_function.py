
import os
import json
import time
import boto3
from boto3.dynamodb.conditions import Attr

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table(os.environ["CONNECTIONS_TABLE"])

COUNTER_ID = os.environ.get("COUNTER_ID", "resume")


def get_connections():
    scan_params = {
        "FilterExpression": Attr("expiresAt").gt(
            int(time.time())
        )
    }

    while True:
        response = table.scan(**scan_params)

        yield from response.get("Items", [])

        if "LastEvaluatedKey" not in response:
            break

        scan_params["ExclusiveStartKey"] = (
            response["LastEvaluatedKey"]
        )


def broadcast_count(count):
    endpoint = os.environ["WEBSOCKET_ENDPOINT"]

    client = boto3.client(
        "apigatewaymanagementapi",
        endpoint_url=endpoint
    )

    message = json.dumps({
        "type": "visitorCount",
        "count": count
    }).encode("utf-8")

    sent = 0

    for connection in get_connections():
        connection_id = connection["connectionId"]

        try:
            client.post_to_connection(
                ConnectionId=connection_id,
                Data=message
            )

            sent += 1

        except client.exceptions.GoneException:
            table.delete_item(
                Key={"connectionId": connection_id}
            )

            print(
                f"Removed stale connection: "
                f"{connection_id}"
            )

    return sent


def lambda_handler(event, context):
    counts = []

    for record in event.get("Records", []):
        if record.get("eventName") not in (
            "INSERT", "MODIFY"
        ):
            continue

        image = record["dynamodb"].get("NewImage", {})

        if image.get("id", {}).get("S") != COUNTER_ID:
            continue

        if "count" in image:
            counts.append(int(image["count"]["N"]))

    if not counts:
        return {"messagesSent": 0}

    latest_count = max(counts)
    sent = broadcast_count(latest_count)

    print(
        f"Broadcast count {latest_count} "
        f"to {sent} connections"
    )

    return {
        "count": latest_count,
        "messagesSent": sent
    }
