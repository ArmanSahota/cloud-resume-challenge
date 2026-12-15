
import os
import json
import time
import boto3
from boto3.dynamodb.conditions import Attr

dynamodb = boto3.resource("dynamodb")

connections_table = dynamodb.Table(
    os.environ["CONNECTIONS_TABLE"]
)

visitors_table = dynamodb.Table(
    os.environ["VISITORS_TABLE"]
)

COUNTER_ID = os.environ.get("COUNTER_ID", "resume")

client = boto3.client(
    "apigatewaymanagementapi",
    endpoint_url=os.environ["WEBSOCKET_ENDPOINT"]
)


def get_visitor_count():
    response = visitors_table.get_item(
        Key={"id": COUNTER_ID},
        ConsistentRead=True
    )

    return int(
        response.get("Item", {}).get("count", 0)
    )


def get_active_connections():
    connections = []

    scan_params = {
        "FilterExpression": (
            Attr("ready").eq(True) &
            Attr("expiresAt").gt(int(time.time()))
        ),
        "ConsistentRead": True
    }

    while True:
        response = connections_table.scan(**scan_params)

        connections.extend(
            response.get("Items", [])
        )

        if "LastEvaluatedKey" not in response:
            break

        scan_params["ExclusiveStartKey"] = (
            response["LastEvaluatedKey"]
        )

    return connections


def broadcast_statistics():
    timestamp = time.time_ns() // 1_000_000

    visitor_count = get_visitor_count()
    connections = get_active_connections()
    active_count = len(connections)

    message = json.dumps({
        "type": "visitorCount",
        "count": visitor_count,
        "activeConnections": active_count,
        "timestamp": timestamp
    }).encode("utf-8")

    sent = 0

    for connection in connections:
        connection_id = connection["connectionId"]

        try:
            client.post_to_connection(
                ConnectionId=connection_id,
                Data=message
            )

            sent += 1

        except client.exceptions.GoneException:
            connections_table.delete_item(
                Key={"connectionId": connection_id}
            )

            print(
                f"Removed stale connection: "
                f"{connection_id}"
            )

    print(
        f"Page views: {visitor_count}, "
        f"Active connections: {active_count}, "
        f"Messages sent: {sent}"
    )

    return {
        "count": visitor_count,
        "activeConnections": active_count,
        "messagesSent": sent
    }


def lambda_handler(event, context):
    for record in event.get("Records", []):
        if record.get("eventName") in (
            "INSERT", "MODIFY", "REMOVE"
        ):
            return broadcast_statistics()

    return {"messagesSent": 0}
